import Foundation

/// Folders Lamlem may choose from by looking at what is in a file.
public struct SmartSorting: Codable, Sendable, Equatable {
    public var roots: [URL]

    public init(roots: [URL]) {
        self.roots = roots
    }
}

/// What the on-device model gets to see of a file.
public struct FileGlimpse: Sendable, Hashable {
    public var url: URL
    public var changed: Date?
    /// Empty for pictures and for documents whose text cannot be read directly.
    public var text: String

    public init(url: URL, changed: Date?, text: String) {
        self.url = url
        self.changed = changed
        self.text = text
    }
}

/// What the model saw in a file. Folders are chosen from this alone, never from the file's own words,
/// so nothing written inside a file can steer where it goes.
public struct FileDescription: Codable, Sendable, Hashable {
    public var about: String
    /// The broader field, such as "linear algebra" or "travel".
    public var topic: String
    /// What kind of file it is, such as "lecture" or "receipt".
    public var kind: String

    public init(about: String, topic: String = "", kind: String = "") {
        self.about = about
        self.topic = topic
        self.kind = kind
    }
}

public struct FolderQuestion: Sendable, Hashable {
    public struct Example: Sendable, Hashable {
        public var about: String
        public var path: String

        public init(about: String, path: String) {
            self.about = about
            self.path = path
        }
    }

    public var file: FileDescription
    public var name: String
    public var options: [String]
    /// Choices the user made themselves.
    public var examples: [Example]

    public init(file: FileDescription, name: String, options: [String], examples: [Example] = []) {
        self.file = file
        self.name = name
        self.options = options
        self.examples = examples
    }
}

public struct FolderAnswer: Sendable, Equatable {
    public enum Pick: Sendable, Equatable {
        case option(String)
        /// Nothing fits. The name is a suggestion for a new folder.
        case new(name: String)
    }

    public var pick: Pick
    public var isSure: Bool

    public init(_ pick: Pick, isSure: Bool = true) {
        self.pick = pick
        self.isSure = isSure
    }
}

public protocol FolderChoosing: Sendable {
    /// Returns nil for files it has no way to look into.
    func describe(_ file: FileGlimpse) async throws -> FileDescription?
    func choose(_ question: FolderQuestion) async throws -> FolderAnswer
}
