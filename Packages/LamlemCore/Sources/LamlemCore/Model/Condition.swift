import Foundation

public enum Condition: Codable, Sendable, Equatable {
    case fileExtension([String])
    case kind(FileKind)
    case nameContains(String)
    /// A regular expression matched against the name without its extension.
    case nameMatches(String)
    case olderThan(days: Int, since: DateField)
    case newerThan(days: Int, since: DateField)
    case largerThan(bytes: Int64)
    case smallerThan(bytes: Int64)
    /// Matches the domain and its subdomains.
    case sourceDomain(String)
    case sourceURLContains(String)
    case isScreenshot
    case pdfTextContains(String)
    /// Decided by reading the document, not by its name.
    case documentType(DocumentType)

    var needsContent: Bool {
        switch self {
        case .pdfTextContains, .documentType: true
        default: false
        }
    }
}

public enum DateField: String, Codable, Sendable {
    case added, created, modified
}
