import Foundation

/// One JSON file that only the user can read. A damaged file is set aside, never overwritten.
struct PrivateJSONFile<Contents: Codable>: Sendable {
    let url: URL

    /// Nil when nothing was saved yet.
    func load() throws -> Contents? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(Contents.self, from: data)
        } catch {
            let aside = url.deletingPathExtension().appendingPathExtension("damaged-\(UUID().uuidString).json")
            try FileManager.default.moveItem(at: url, to: aside)
            throw error
        }
    }

    func save(_ contents: Contents) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(contents).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
