import LamlemCore

/// Remembers answers while a rule is edited, so the same document is not read again on every keystroke.
public actor CachingClassifier: DocumentClassifying {
    private let base: any DocumentClassifying
    private var answers: [String: DocumentInsight] = [:]

    public init(_ base: any DocumentClassifying) {
        self.base = base
    }

    public func classify(text: String) async throws -> DocumentInsight {
        if let answer = answers[text] { return answer }
        let answer = try await base.classify(text: text)
        if answers.count >= 200 { answers.removeAll() }
        answers[text] = answer
        return answer
    }
}
