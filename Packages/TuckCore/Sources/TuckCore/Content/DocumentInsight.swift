import Foundation

public enum DocumentType: String, Codable, Sendable, CaseIterable {
    case invoice, receipt, bankStatement, contract, resume
    case lectureSlides, assignment, researchPaper, other
}

public struct DocumentInsight: Sendable, Equatable {
    public var type: DocumentType
    public var vendor: String?
    public var date: Date?

    public init(type: DocumentType, vendor: String? = nil, date: Date? = nil) {
        self.type = type
        self.vendor = vendor
        self.date = date
    }
}

/// Anything that can read a document's text and say what it is.
public protocol DocumentClassifying: Sendable {
    func classify(text: String) async throws -> DocumentInsight
}
