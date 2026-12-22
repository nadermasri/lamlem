import Foundation

/// Reads a document at most once, and only if a rule asks about its content.
actor FileContent {
    private let file: FileInfo
    private let classifier: (any DocumentClassifying)?
    private var cachedText: String?
    private var cachedInsight: DocumentInsight?
    private(set) var about: String?

    init(file: FileInfo, classifier: (any DocumentClassifying)?) {
        self.file = file
        self.classifier = classifier
    }

    func text() throws(HoldError) -> String {
        if let cachedText { return cachedText }
        do {
            let text = try PDFTextExtractor.text(of: file.url)
            cachedText = text
            return text
        } catch {
            throw HoldError(reason: .unreadableDocument)
        }
    }

    func describe(as about: String?) {
        self.about = about
    }

    func insight() async throws(HoldError) -> DocumentInsight {
        if let cachedInsight { return cachedInsight }
        guard let classifier else { throw HoldError(reason: .intelligenceUnavailable) }
        let text = try text()
        guard !text.isEmpty else { throw HoldError(reason: .unreadableDocument) }
        do {
            let insight = try await classifier.classify(text: text)
            cachedInsight = insight
            return insight
        } catch {
            throw HoldError(reason: .intelligenceUnavailable)
        }
    }
}

struct HoldError: Error {
    let reason: HoldReason
}
