import Foundation

/// Saves each folder's rules, in order, as one JSON file only the user can read.
public struct RuleStore: Sendable {
    private struct Contents: Codable {
        var version = 1
        var rules: [String: [Rule]]
    }

    private let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// Nil when nothing was saved yet. A file that cannot be read is set aside, never overwritten.
    public func load() throws -> [String: [Rule]]? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(Contents.self, from: data).rules
        } catch {
            let aside = url.deletingPathExtension().appendingPathExtension("damaged-\(UUID().uuidString).json")
            try FileManager.default.moveItem(at: url, to: aside)
            throw error
        }
    }

    public func save(_ rules: [String: [Rule]]) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(Contents(rules: rules)).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
