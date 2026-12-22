import Foundation

/// Understands short English sentences such as
/// "move PDF invoices to Documents/Invoices and rename them with the date". Works by keywords, not AI.
public struct RuleParser: RuleDescribing {
    private let base: URL
    private let canReadDocuments: Bool

    /// Without document reading, words like "invoices" are matched against the file name instead.
    public init(base: URL, canReadDocuments: Bool) {
        self.base = base
        self.canReadDocuments = canReadDocuments
    }

    public func rule(from text: String) async -> Rule? { parse(text) }

    func parse(_ text: String) -> Rule? {
        var rest = PhraseReader(text)
        // Actions go first and take their words with them, so a folder named Invoices is not a condition.
        let rename = rename(&rest)
        let tags = tags(&rest)
        let place = place(&rest)
        let conditions = conditions(&rest)
        let actions = [rename, tags, place.action].compactMap { $0 }
        guard !conditions.isEmpty || !actions.isEmpty else { return nil }

        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = place.name ?? String(words.prefix(40))
        return Rule(name: name.prefix(1).uppercased() + name.dropFirst(), conditions: conditions, actions: actions)
    }

    // MARK: Actions

    private func rename(_ rest: inout PhraseReader) -> Action? {
        if let match = rest.take(#"\brename\s+(?:\w+\s+){0,3}?(?:to|as)\s+["“]([^"”]+)["”]"#)
            ?? rest.take(#"\brename\s+(?:\w+\s+){0,3}?(?:to|as)\s+([^,]*\{\w+\}(?:[^,\s]*\s*\{\w+\})*)"#) {
            return .rename(template: match[1].trimmingCharacters(in: .whitespaces))
        }
        let pattern = #"\brename\s+(?:\w+\s+){0,3}?(?:with|by|using)\s+"#
            + #"((?:(?:the|their|its|and|date|vendor|company|name|number|counter)\b[\s,]*)+)"#
        guard let match = rest.take(pattern) else { return nil }
        let words = match[1].lowercased()
        var tokens: [String] = []
        if words.contains("date") { tokens.append("{date}") }
        if words.contains("vendor") || words.contains("company") { tokens.append("{vendor}") }
        if words.contains("name") || !words.contains("vendor") && !words.contains("company") {
            tokens.append("{name}")
        }
        if words.contains("number") || words.contains("counter") { tokens.append("{counter}") }
        return .rename(template: tokens.joined(separator: " "))
    }

    private func tags(_ rest: inout PhraseReader) -> Action? {
        let match = rest.take(#"\btag\s+(?:(?:them|it|files)\s+)?(?:as\s+|with\s+)?["“]([^"”]+)["”]"#)
            ?? rest.take(#"\btag\s+(?:(?:them|it|files)\s+)?(?:as\s+|with\s+)([\p{L}\d-]+)"#)
        return match.map { .addTags([$0[1]]) }
    }

    private func place(_ rest: inout PhraseReader) -> (action: Action?, name: String?) {
        if rest.take(#"\b(?:(?:to|in|into)\s+(?:the\s+)?(?:trash|bin)|delete|trash|throw\s+away)\b"#) != nil {
            return (.moveToTrash, nil)
        }
        let isCopy = rest.contains(#"\bcopy\b"#)
        let end = #"(?=\s+(?:and|then|when|if|older|newer|larger|bigger|smaller|from)\b|[,.;](?:\s|$)|\s*$)"#
        guard rest.contains(#"\b(?:move|copy|put|send|file|sort|store|save)\b"#),
              let match = rest.take(#"\b(?:to|into|in)\s+(?:the\s+|my\s+|a\s+)?["“]?([^"”,;]+?)["”]?(?:\s+folder)?"# + end),
              let url = Destination.url(for: match[1], in: base)
        else { return (nil, nil) }
        return (isCopy ? .copy(to: url) : .move(to: url), url.lastPathComponent)
    }

    // MARK: Conditions

    private func conditions(_ rest: inout PhraseReader) -> [Condition] {
        var found: [Condition] = []
        func add(_ condition: Condition?) {
            if let condition, !found.contains(condition) { found.append(condition) }
        }
        add(name(&rest))
        add(age(&rest))
        add(size(&rest))
        add(rest.take(#"\bfrom\s+(?:https?://)?((?:[\w-]+\.)+[a-z]{2,})"#).map { .sourceDomain($0[1].lowercased()) })

        var extensions: [String] = []
        while let match = rest.take(#"(?<![\w.])\.([a-z0-9]{2,5})\b"#) { extensions.append(match[1].lowercased()) }
        if !extensions.isEmpty { add(.fileExtension(extensions)) }

        if rest.take(#"\bscreen\s?shots?\b"#) != nil { add(.isScreenshot) }
        for (pattern, type, word) in Self.documents where rest.take(pattern) != nil {
            add(canReadDocuments ? .documentType(type) : .nameContains(word))
        }
        for (pattern, kind) in Self.kinds where rest.take(pattern) != nil { add(.kind(kind)) }
        return found
    }

    private func name(_ rest: inout PhraseReader) -> Condition? {
        let match = rest.take(#"\b(?:named|called|containing|contains?|with)\s+["“]([^"”]+)["”](?:\s+in\s+(?:the|their)\s+names?)?"#)
            ?? rest.take(#"\bwith\s+([\p{L}\d_-]+)\s+in\s+(?:the|their)\s+names?\b"#)
            ?? rest.take(#"\b(?:named|called)\s+([\p{L}\d_-]+)"#)
        return match.map { .nameContains($0[1]) }
    }

    private func age(_ rest: inout PhraseReader) -> Condition? {
        guard let match = rest.take(#"\b(older|newer)\s+than\s+(\d{1,4}|a|an|one)\s+(day|week|month|year)s?\b"#)
        else { return nil }
        let unit = ["day": 1, "week": 7, "month": 30, "year": 365][match[3].lowercased()] ?? 1
        let days = (Int(match[2]) ?? 1) * unit
        return match[1].lowercased() == "older" ? .olderThan(days: days, since: .added) : .newerThan(days: days, since: .added)
    }

    private func size(_ rest: inout PhraseReader) -> Condition? {
        let pattern = #"\b(larger|bigger|more|over|smaller|less|under)\s+(?:than\s+)?(\d{1,6}(?:\.\d+)?)\s*(kb|mb|gb)\b"#
        guard let match = rest.take(pattern), let number = Double(match[2]) else { return nil }
        let unit = ["kb": 1e3, "mb": 1e6, "gb": 1e9][match[3].lowercased()] ?? 1e6
        let bytes = Int64(number * unit)
        return ["smaller", "less", "under"].contains(match[1].lowercased())
            ? .smallerThan(bytes: bytes) : .largerThan(bytes: bytes)
    }

    private static let documents: [(String, DocumentType, String)] = [
        (#"\binvoices?\b"#, .invoice, "invoice"), (#"\breceipts?\b"#, .receipt, "receipt"),
        (#"\bbank\s+statements?\b"#, .bankStatement, "statement"), (#"\bcontracts?\b"#, .contract, "contract"),
        (#"\b(?:resumes?|cvs?)\b"#, .resume, "resume"), (#"\blecture(?:\s+slides?|s)?\b"#, .lectureSlides, "lecture"),
        (#"\bassignments?\b"#, .assignment, "assignment"), (#"\bresearch\s+papers?\b"#, .researchPaper, "paper")
    ]

    private static let kinds: [(String, FileKind)] = [
        (#"\bpdfs?\b"#, .pdf), (#"\b(?:images?|photos?|pictures?)\b"#, .image), (#"\b(?:videos?|movies?)\b"#, .video),
        (#"\b(?:audio|music|songs?)\b"#, .audio), (#"\b(?:archives?|zips?)\b"#, .archive),
        (#"\b(?:installers?|disk\s+images?|dmgs?)\b"#, .installer), (#"\bspreadsheets?\b"#, .spreadsheet),
        (#"\b(?:presentations?|slides?)\b"#, .presentation), (#"\bdocuments?\b"#, .document)
    ]
}
