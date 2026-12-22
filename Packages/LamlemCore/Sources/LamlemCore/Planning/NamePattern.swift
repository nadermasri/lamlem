import Foundation

/// A regular expression typed by a person. Gives up on patterns that would take practically forever.
struct NamePattern {
    struct TookTooLong: Error {}

    private let regex: NSRegularExpression

    init?(_ pattern: String) {
        guard !pattern.isEmpty,
              let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive)
        else { return nil }
        self.regex = regex
    }

    func matches(_ name: String, within limit: Duration = .milliseconds(200)) throws(TookTooLong) -> Bool {
        let deadline = ContinuousClock.now + limit
        var isMatch = false
        var isLate = false
        regex.enumerateMatches(
            in: name, options: .reportProgress, range: NSRange(name.startIndex..., in: name)
        ) { result, flags, stop in
            if result != nil {
                isMatch = true
                stop.pointee = true
            } else if flags.contains(.internalError) || ContinuousClock.now > deadline {
                isLate = true
                stop.pointee = true
            }
        }
        if isLate, !isMatch { throw TookTooLong() }
        return isMatch
    }
}
