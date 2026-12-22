import Foundation

public struct FileInfo: Sendable, Equatable {
    public var url: URL
    public var size: Int64
    public var added: Date
    public var created: Date
    public var modified: Date
    public var sourceURLs: [String]
    public var isScreenshot: Bool

    public init(
        url: URL,
        size: Int64,
        added: Date,
        created: Date,
        modified: Date,
        sourceURLs: [String] = [],
        isScreenshot: Bool = false
    ) {
        self.url = url
        self.size = size
        self.added = added
        self.created = created
        self.modified = modified
        self.sourceURLs = sourceURLs
        self.isScreenshot = isScreenshot
    }

    public var baseName: String { url.deletingPathExtension().lastPathComponent }
    public var fileExtension: String { url.pathExtension.lowercased() }
    public var kind: FileKind { .of(fileExtension: fileExtension) }

    public func date(_ field: DateField) -> Date {
        switch field {
        case .added: added
        case .created: created
        case .modified: modified
        }
    }
}
