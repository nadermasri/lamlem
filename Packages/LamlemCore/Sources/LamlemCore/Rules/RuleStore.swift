import Foundation

/// Saves each folder's rules, in order.
public struct RuleStore: Sendable {
    private struct Contents: Codable {
        var version = 1
        var rules: [String: [Rule]]
    }

    private let file: PrivateJSONFile<Contents>

    public init(url: URL) {
        file = PrivateJSONFile(url: url)
    }

    /// Nil when nothing was saved yet.
    public func load() throws -> [String: [Rule]]? {
        try file.load()?.rules
    }

    public func save(_ rules: [String: [Rule]]) throws {
        try file.save(Contents(rules: rules))
    }
}
