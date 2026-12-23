import AppKit

extension Rule {
    public var smartSorting: SmartSorting? {
        for case .sortByContent(let sorting) in actions { return sorting }
        return nil
    }

    public var isSmart: Bool { smartSorting != nil }

    /// Looks only at the kind of file, so it would take files that have a better place.
    /// Study documents count too, since they usually belong to a course.
    private var isBroad: Bool {
        // My folders takes only files that name a course, and People only photos with a face.
        if peopleSorting != nil || actions.contains(where: { if case .file = $0 { true } else { false } }) { return false }
        return conditions.allSatisfy { condition in
            switch condition {
            case .kind, .fileExtension, .isScreenshot: true
            case .documentType(let type): [.lectureSlides, .assignment, .researchPaper].contains(type)
            default: false
            }
        }
    }

    /// Puts a smart rule ahead of broad rules and behind exact ones.
    public static func adding(smart rule: Rule, to rules: [Rule]) -> [Rule] {
        var rules = rules
        rules.insert(rule, at: rules.firstIndex(where: \.isBroad) ?? rules.endIndex)
        return rules
    }
}

extension StepBuilder {
    func place(byContent sorting: SmartSorting) async throws(HoldError) -> URL {
        // Without the model, the other rules take over.
        guard let smart else { throw HoldError(reason: .noPlace) }
        if isPreview { throw HoldError(reason: .notChecked) }
        let roots = sorting.roots.filter(allowed.contains)
        if roots.isEmpty {
            throw HoldError(reason: sorting.roots.first.map { .folderNotAllowed($0) } ?? .invalidRule)
        }
        var trees: [(url: URL, tree: FolderTree)] = []
        for root in roots { trees.append((root, await folders.tree(of: root))) }
        let choices = SmartFolders(roots: trees, excluding: file.url.deletingLastPathComponent())
        let glimpse = FileGlimpse(url: file.url, changed: file.modified, text: await readableText())
        let result: SmartFiler.Result
        do {
            result = try await smart.place(glimpse, in: choices)
        } catch {
            throw HoldError(reason: .notUnderstood)
        }
        await content.describe(as: result.about)
        switch result.place {
        case .folder(let url): return url
        case .suggestion(let url, let isNew): throw HoldError(reason: .suggestsFolder(url, isNew: isNew))
        case .none: throw HoldError(reason: result.about == nil ? .noPlace : .notUnderstood)
        }
    }

    private func readableText() async -> String {
        switch file.kind {
        case .pdf: return (try? await content.text()) ?? ""
        case .document:
            // Web pages are left out, since reading them could load things from the internet.
            guard file.size < 20_000_000, ["txt", "md", "rtf", "doc", "docx", "odt"].contains(file.fileExtension),
                  let text = try? NSAttributedString(url: file.url, options: [:], documentAttributes: nil)
            else { return "" }
            return text.string.trimmingCharacters(in: .whitespacesAndNewlines)
        default: return ""
        }
    }
}
