import Foundation

/// Files the user wants to leave where they are, so they are not asked about again.
public struct KeptFiles: Codable, Sendable, Equatable {
    private var files: [String: FileIdentity] = [:]

    public init() {}

    /// Editing a file changes nothing, but another file under the same name counts as new.
    public func contains(_ url: URL) -> Bool {
        guard let kept = files[Self.key(url)], let current = FileIdentity.of(url) else { return false }
        return current.isSameFile(as: kept)
    }

    public mutating func add(_ url: URL) {
        files[Self.key(url)] = FileIdentity.of(url)
    }

    public mutating func removeAll(in folder: URL) {
        files = files.filter { Self.folder(of: $0.key) != Self.key(folder) }
    }

    /// Drops files that are gone from a folder.
    public mutating func tidy(_ folder: URL, present: [URL]) {
        let present = Set(present.map(Self.key))
        files = files.filter { Self.folder(of: $0.key) != Self.key(folder) || present.contains($0.key) }
    }

    private static func key(_ url: URL) -> String { url.standardizedFileURL.path }
    private static func folder(of path: String) -> String { (path as NSString).deletingLastPathComponent }
}

public struct KeptFilesStore: Sendable {
    private let file: PrivateJSONFile<KeptFiles>

    public init(url: URL) {
        file = PrivateJSONFile(url: url)
    }

    public func load() throws -> KeptFiles? { try file.load() }
    public func save(_ files: KeptFiles) throws { try file.save(files) }
}
