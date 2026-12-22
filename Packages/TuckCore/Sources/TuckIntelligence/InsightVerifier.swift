import Foundation

/// Rejects details the model may have made up, since they end up in file names.
enum InsightVerifier {
    static func vendor(_ candidate: String, in text: String) -> String? {
        let vendor = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (2...60).contains(vendor.count),
              collapsed(text).range(of: collapsed(vendor), options: [.caseInsensitive, .diacriticInsensitive]) != nil
        else { return nil }
        return vendor
    }

    static func date(_ candidate: String, in text: String, now: Date = .now) -> Date? {
        let parts = candidate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let components = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)
        guard components.isValidDate(in: calendar),
              let date = calendar.date(from: components),
              parts[0] >= 1990,
              date < now.addingTimeInterval(366 * 86_400),
              westernDigits(text).contains(String(parts[0]))
        else { return nil }
        return date
    }

    private static func collapsed(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static func westernDigits(_ text: String) -> String {
        String(text.map { character in
            character.isNumber ? character.wholeNumberValue.map { Character(String($0)) } ?? character : character
        })
    }
}
