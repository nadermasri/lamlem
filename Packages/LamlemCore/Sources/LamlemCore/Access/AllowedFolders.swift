import Foundation

/// The folders that can be used right now. Access to a folder includes everything inside it.
public struct AllowedFolders: Sendable, Equatable {
    public static let all = AllowedFolders(roots: nil)

    private let roots: [[String]]?

    public init(_ folders: [URL]) {
        roots = folders.map(\.standardizedFileURL.pathComponents)
    }

    private init(roots: [[String]]?) {
        self.roots = roots
    }

    public func contains(_ url: URL) -> Bool {
        guard let roots else { return true }
        let path = url.standardizedFileURL.pathComponents
        return roots.contains { path.starts(with: $0) }
    }

    /// Folders the rules move or copy into that are not allowed yet.
    public func missing(for rules: [Rule]) -> [URL] {
        var missing: [URL] = []
        for action in rules.flatMap(\.actions) {
            switch action {
            case .move(let folder), .copy(let folder):
                if !contains(folder), !missing.contains(folder) { missing.append(folder) }
            case .file(let system):
                if !contains(system.root), !missing.contains(system.root) { missing.append(system.root) }
            case .sortByContent(let sorting):
                missing += sorting.roots.filter { !contains($0) && !missing.contains($0) }
            case .sortByPerson(let sorting):
                if !contains(sorting.root), !missing.contains(sorting.root) { missing.append(sorting.root) }
            case .rename, .addTags, .moveToTrash: break
            }
        }
        return missing
    }
}
