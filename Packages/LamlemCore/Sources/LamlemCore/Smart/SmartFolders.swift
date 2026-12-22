import Foundation

/// The folders to choose from, named the way they are shown to the model, such as "School/Fall 2026/CS 201".
struct SmartFolders: Sendable {
    private(set) var paths: [[String]] = []
    private(set) var rootNames: [String] = []
    private var roots: [String: URL] = [:]

    init(roots: [(url: URL, tree: FolderTree)], excluding inbox: URL) {
        let inbox = inbox.standardizedFileURL.pathComponents
        for (root, tree) in roots {
            var name = root.lastPathComponent
            var number = 2
            while self.roots[name] != nil {
                name = "\(root.lastPathComponent) \(number)"
                number += 1
            }
            self.roots[name] = root
            rootNames.append(name)
            let others = roots.map(\.url.standardizedFileURL.pathComponents).filter { $0 != root.standardizedFileURL.pathComponents }
            for path in Self.current(tree, root: root) {
                let full = root.standardizedFileURL.pathComponents + path
                // A chosen folder inside another one is listed once, under its own name.
                guard !full.starts(with: inbox), !others.contains(where: { full.starts(with: $0) && $0.count > root.pathComponents.count })
                else { continue }
                paths.append([name] + path)
            }
            if paths.last?.first != name { paths.append([name]) }
        }
    }

    func url(_ path: [String]) -> URL? {
        guard let first = path.first, let root = roots[first] else { return nil }
        return path.dropFirst().reduce(root) { $0.appending(path: $1, directoryHint: .isDirectory) }
    }

    func path(of url: URL) -> [String]? {
        let target = url.standardizedFileURL.pathComponents
        let matches = roots.map { ($0.key, $0.value.standardizedFileURL.pathComponents) }.filter { target.starts(with: $0.1) }
        guard let (name, root) = matches.max(by: { $0.1.count < $1.1.count }) else { return nil }
        return [name] + target.dropFirst(root.count)
    }

    /// Folders that stand for a topic: not a container of other topics, and not one kind of file such as Lectures.
    var topics: [[String]] {
        let known = Set(paths)
        let plain = paths.filter { !isType($0, among: known) }
        let parents = Set(plain.map { Array($0.dropLast()) })
        return plain.filter { !parents.contains($0) }
    }

    func types(in topic: [String]) -> [[String]] {
        let known = Set(paths)
        return paths.filter { $0.count == topic.count + 1 && $0.starts(with: topic) && isType($0, among: known) }
    }

    /// The name most other topics use for this kind of file.
    func usualName(for type: FilingType) -> String? {
        let known = Set(paths)
        let names = paths.filter { isType($0, among: known) }.compactMap(\.last).filter { FilingType.of($0) == type }
        let counts = Dictionary(grouping: names, by: \.self).mapValues(\.count)
        return counts.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
    }

    private func isType(_ path: [String], among known: Set<[String]>) -> Bool {
        path.count > 2 && known.contains(Array(path.dropLast())) && FilingType.of(path.last ?? "") != nil
    }

    /// Leaves out past semesters, where the same course may have the same folders.
    private static func current(_ tree: FolderTree, root: URL) -> [[String]] {
        let system = FilingSystem.guess(root: root, tree: tree)
        guard system.isComplete, let period = system.currentPeriod, let depth = system.levels.firstIndex(of: .period)
        else { return tree.paths }
        let past = Set(system.periods(in: tree)).subtracting([period])
        return tree.paths.filter { $0.count <= depth || !past.contains($0[depth]) }
    }
}
