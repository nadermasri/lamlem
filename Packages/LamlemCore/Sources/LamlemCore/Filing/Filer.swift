import Foundation

/// Finds the folder a file belongs in. When it is not sure, it says so instead of guessing.
struct Filer {
    enum Place: Equatable {
        case folder(URL)
        /// The course is clear, but not which of its folders.
        case unsure(subject: String)
        case none
    }

    let system: FilingSystem
    let tree: FolderTree

    func place(name: String, text: String, type document: DocumentType?) -> Place {
        guard let subject = subject(name: FilingText(name), text: FilingText(String(text.prefix(1500)))) else { return .none }
        guard let typeDepth = system.levels.firstIndex(of: .type), typeDepth >= subject.count else {
            return .folder(url(subject))
        }
        // The title of a document is near its start.
        let type = FilingType.of(name) ?? FilingType.of(String(text.prefix(200))) ?? document.flatMap(FilingType.of)
        guard let type, let folder = folder(for: type, in: subject, depth: typeDepth) else {
            return .unsure(subject: subject.last ?? "")
        }
        return .folder(url(folder))
    }

    /// The one course the file mentions. Its name counts more than its text, and a code more than a title.
    private func subject(name: FilingText, text: FilingText) -> [String]? {
        guard let depth = system.levels.firstIndex(of: .subject) else { return nil }
        var best: (path: [String], score: Int)?
        var isTied = false
        for path in tree.paths where path.count == depth + 1 && isCurrent(path) {
            let (code, title) = FilingText(path[depth]).parts
            var score = 0
            if let code { score += name.contains(code) ? 10 : text.contains(code) ? 6 : 0 }
            // Short titles such as "Art" are too common to look for in the text.
            if title.length >= 2 { score += name.contains(title) ? 8 : title.length >= 5 && text.contains(title) ? 5 : 0 }
            guard score > 0 else { continue }
            if score == best?.score { isTied = true }
            if score > best?.score ?? 0 {
                best = (path, score)
                isTied = false
            }
        }
        return isTied ? nil : best?.path
    }

    private func isCurrent(_ path: [String]) -> Bool {
        guard let period = system.currentPeriod, let depth = system.levels.firstIndex(of: .period), depth < path.count
        else { return true }
        return path[depth] == period
    }

    /// The course's own folder for this kind of file, or a new one named as in most other courses.
    private func folder(for type: FilingType, in subject: [String], depth: Int) -> [String]? {
        let typed = tree.paths.filter { $0.count == depth + 1 && FilingType.of($0[depth]) == type }
        let own = typed.filter { $0.starts(with: subject) }
        if !own.isEmpty { return own.count == 1 ? own[0] : nil }
        guard depth == subject.count else { return nil }
        let names = Dictionary(grouping: typed.map { $0[depth] }, by: \.self).mapValues(\.count)
        return names.max { ($0.value, $1.key) < ($1.value, $0.key) }.map { subject + [$0.key] }
    }

    private func url(_ path: [String]) -> URL {
        path.reduce(system.root) { $0.appending(path: $1, directoryHint: .isDirectory) }
    }
}

/// Scans each root once for a whole plan.
actor FolderIndex {
    private var trees: [URL: FolderTree] = [:]

    func tree(of root: URL) -> FolderTree {
        if let tree = trees[root] { return tree }
        let tree = FolderTree.scan(root)
        trees[root] = tree
        return tree
    }
}
