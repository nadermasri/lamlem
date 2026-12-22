import Foundation

/// Text that shrinks as phrases are recognized, so no word is used twice.
struct PhraseReader {
    private var text: String

    init(_ text: String) {
        self.text = String(text.prefix(500))
    }

    func contains(_ pattern: String) -> Bool { match(pattern) != nil }

    /// Removes the first match and returns its groups. Group 0 is the whole match.
    mutating func take(_ pattern: String) -> [String]? {
        guard let result = match(pattern), let whole = Range(result.range, in: text) else { return nil }
        let groups = (0..<result.numberOfRanges).map { index in
            Range(result.range(at: index), in: text).map { String(text[$0]) } ?? ""
        }
        text.replaceSubrange(whole, with: " ")
        return groups
    }

    private func match(_ pattern: String) -> NSTextCheckingResult? {
        let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive)
        return regex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
    }
}
