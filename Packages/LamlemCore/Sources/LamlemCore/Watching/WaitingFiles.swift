import Foundation

/// New files that could not be sorted when they arrived, and should be tried again.
public struct WaitingFiles: Codable, Sendable, Equatable {
    public struct Entry: Codable, Sendable, Equatable {
        public var folderID: String
        public var url: URL
        var identity: FileIdentity
        /// Set when a file only has to get older. Then only the rules that were on when it arrived may take it.
        public var ageRules: Set<UUID>?
    }

    public private(set) var entries: [Entry] = []

    public init() {}

    public mutating func add(_ files: [URL], in folderID: String, ageRules: Set<UUID>? = nil) {
        remove(files, in: folderID)
        entries += files.compactMap { url in
            FileIdentity.of(url).map { .init(folderID: folderID, url: url, identity: $0, ageRules: ageRules) }
        }
    }

    public mutating func remove(_ files: [URL], in folderID: String) {
        let files = Set(files)
        entries.removeAll { $0.folderID == folderID && files.contains($0.url) }
    }

    public mutating func keepFolders(_ ids: Set<String>) {
        entries.removeAll { !ids.contains($0.folderID) }
    }

    /// Forgets files that were moved, deleted or replaced, and files whose rules are gone.
    public mutating func tidy(_ folderID: String, rules: [Rule]) {
        let ids = Set(rules.map(\.id))
        entries.removeAll { entry in
            guard entry.folderID == folderID else { return false }
            if let ageRules = entry.ageRules, ageRules.isDisjoint(with: ids) { return true }
            return FileIdentity.of(entry.url)?.isSameFile(as: entry.identity) != true
        }
    }
}

public struct WaitingStore: Sendable {
    private struct Contents: Codable {
        var version = 1
        var waiting: WaitingFiles
    }

    private let file: PrivateJSONFile<Contents>

    public init(url: URL) {
        file = PrivateJSONFile(url: url)
    }

    public func load() throws -> WaitingFiles {
        try file.load()?.waiting ?? WaitingFiles()
    }

    public func save(_ waiting: WaitingFiles) throws {
        try file.save(Contents(waiting: waiting))
    }
}
