import Foundation

/// Finds patterns worth a rule. Sees names, dates and download addresses, never what is inside a file.
public protocol Suggester: Sendable {
    func suggestions(for files: [FileInfo], in folder: URL, now: Date) async -> [Suggestion]
}

extension Suggester {
    /// Looks only at files that no rule takes care of, including rules that are turned off.
    public func suggestions(for folder: URL, rules: [Rule], base: URL, now: Date = .now) async throws -> [Suggestion] {
        let cheap = rules.filter { rule in
            // Filing looks at nearly every file but takes only those that fit.
            !rule.conditions.contains(where: \.needsContent) && !rule.looksInside
                && !rule.actions.contains { if case .file = $0 { true } else { false } }
        }
        var left: [FileInfo] = []
        let urls = try FileInspector.files(in: folder)
        let names = Set(urls.map(\.lastPathComponent))
        for url in urls {
            try Task.checkCancellation()
            guard !PartialDownload.isPartial(url.lastPathComponent, among: names), let file = FileInspector.inspect(url) else { continue }
            if await !Self.isTaken(file, by: cheap, now: now) { left.append(file) }
        }
        return await suggestions(for: left, in: folder, now: now).filter { suggestion in
            !Self.isKnown(suggestion, rules: rules) && !Self.isAlreadyThere(suggestion, folder: folder, base: base)
        }
    }

    private static func isTaken(_ file: FileInfo, by rules: [Rule], now: Date) async -> Bool {
        let evaluator = ConditionEvaluator(file: file, content: FileContent(file: file, classifier: nil), now: now)
        for rule in rules {
            if let matches = try? await evaluator.matches(rule), matches { return true }
        }
        return false
    }

    /// Rules that read documents are not run here, so their names are the hint.
    private static func isKnown(_ suggestion: Suggestion, rules: [Rule]) -> Bool {
        guard case .name(let word) = suggestion.pattern else { return false }
        return rules.contains { $0.name.localizedStandardContains(word) }
    }

    /// True in a folder that already collects these files.
    private static func isAlreadyThere(_ suggestion: Suggestion, folder: URL, base: URL) -> Bool {
        let folder = folder.standardizedFileURL
        if case .name(let word) = suggestion.pattern, folder.lastPathComponent.localizedStandardContains(word) {
            return true
        }
        return suggestion.rule(in: base, name: "").actions.contains { action in
            guard case .move(let target) = action else { return false }
            return target.standardizedFileURL.path == folder.path
                || target.lastPathComponent.foldedForMatching == folder.lastPathComponent.foldedForMatching
        }
    }
}
