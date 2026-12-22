import Foundation

/// A folder the user let the app use.
public struct FolderGrant: Codable, Identifiable, Sendable, Equatable {
    public var id: UUID
    /// Where the folder was last seen.
    public var url: URL
    public var isWatched: Bool
    /// The proof of permission macOS gave. Nil once access was removed.
    public var bookmark: Data?

    public init(id: UUID = UUID(), url: URL, isWatched: Bool, bookmark: Data?) {
        self.id = id
        self.url = url
        self.isWatched = isWatched
        self.bookmark = bookmark
    }
}

public struct GrantStore: Sendable {
    private struct Contents: Codable {
        var version = 1
        var folders: [FolderGrant]
    }

    private let file: PrivateJSONFile<Contents>

    public init(url: URL) {
        file = PrivateJSONFile(url: url)
    }

    public func load() throws -> [FolderGrant] {
        try file.load()?.folders ?? []
    }

    public func save(_ folders: [FolderGrant]) throws {
        try file.save(Contents(folders: folders))
    }
}
