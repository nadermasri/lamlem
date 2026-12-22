import Foundation

struct ConditionEvaluator {
    let file: FileInfo
    let content: FileContent
    let now: Date

    /// Checks cheap conditions first so documents are read only when the answer depends on it.
    func matches(_ rule: Rule) async throws(HoldError) -> Bool {
        guard !rule.conditions.isEmpty else { return false }
        let ordered = rule.conditions.filter { !$0.needsContent } + rule.conditions.filter(\.needsContent)
        var held: HoldError?

        for condition in ordered {
            do throws(HoldError) {
                let result = try await matches(condition)
                if rule.matchMode == .any, result { return true }
                if rule.matchMode == .all, !result { return false }
            } catch {
                held = error
            }
        }
        if let held { throw held }
        return rule.matchMode == .all
    }

    private func matches(_ condition: Condition) async throws(HoldError) -> Bool {
        switch condition {
        case .fileExtension(let extensions):
            return extensions.contains { $0.lowercased().trimmingCharacters(in: ["."]) == file.fileExtension }
        case .kind(let kind):
            return file.kind == kind
        case .nameContains(let text):
            return file.baseName.localizedStandardContains(text)
        case .nameMatches(let pattern):
            guard let matches = try? NamePattern(pattern)?.matches(file.baseName) else {
                throw HoldError(reason: .invalidRule)
            }
            return matches
        case .olderThan(let days, let field):
            return age(field) > Double(days)
        case .newerThan(let days, let field):
            return age(field) < Double(days)
        case .largerThan(let bytes):
            return file.size > bytes
        case .smallerThan(let bytes):
            return file.size < bytes
        case .sourceDomain(let domain):
            return file.sourceURLs.contains { isURL($0, in: domain) }
        case .sourceURLContains(let text):
            return file.sourceURLs.contains { $0.localizedCaseInsensitiveContains(text) }
        case .isScreenshot:
            return file.isScreenshot
        case .pdfTextContains(let text):
            guard file.kind == .pdf else { return false }
            return try await content.text().localizedStandardContains(text)
        case .documentType(let type):
            guard file.kind == .pdf else { return false }
            return try await content.insight().type == type
        }
    }

    private func age(_ field: DateField) -> Double {
        now.timeIntervalSince(file.date(field)) / 86_400
    }

    private func isURL(_ string: String, in domain: String) -> Bool {
        guard let host = URL(string: string)?.host()?.lowercased() else { return false }
        let domain = domain.lowercased()
        return host == domain || host.hasSuffix("." + domain)
    }
}
