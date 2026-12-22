import Foundation
import LamlemCore

extension Rule {
    var filingSystem: FilingSystem? {
        for case .file(let system) in actions { return system }
        return nil
    }
}

extension MainModel {
    /// One course and the folders in it.
    struct FilingGroup: Identifiable {
        let url: URL
        let folders: [URL]

        var id: URL { url }
        var name: String { url.lastPathComponent }
    }

    static let filingKey = "filing"

    func filingRule(in folderID: String) -> Rule? {
        folders.first { $0.id == folderID }?.rules.first { $0.filingSystem != nil }
    }

    /// Asks once, in the folder where downloads arrive, whether the user keeps their own folders.
    func shouldAskAboutFiling(_ folder: WatchedFolder) -> Bool {
        folder.access == .ready && folder.url.lastPathComponent == "Downloads"
            && !(preferences.dismissedSuggestions[folder.id] ?? []).contains(Self.filingKey)
            && !folders.contains { filingRule(in: $0.id) != nil || smartRule(in: $0.id) != nil }
    }

    func stopAskingAboutFiling(_ folder: WatchedFolder) {
        preferences.dismissedSuggestions[folder.id, default: []].append(Self.filingKey)
    }

    func rule(filingInto system: FilingSystem, in folderID: String) -> Rule {
        let kinds: [FileKind] = [.pdf, .document, .presentation, .spreadsheet, .image, .archive]
        var rule = filingRule(in: folderID) ?? Rule(
            name: String(localized: "My folders"), matchMode: .any, conditions: kinds.map { .kind($0) }, actions: [])
        rule.actions = [.file(system)]
        return rule
    }

    /// The courses offered under Move to, from the current semester only.
    func loadFilingChoices() {
        let systems = folders.compactMap { folder in filingRule(in: folder.id)?.filingSystem.map { (folder.id, $0) } }
        guard !systems.isEmpty else { return filingChoices = [:] }
        Task {
            var choices: [String: [FilingGroup]] = [:]
            for (id, system) in systems { choices[id] = Self.groups(in: await Self.scan(system.root), system) }
            filingChoices = choices
        }
    }

    @concurrent
    nonisolated static func scan(_ root: URL) async -> FolderTree { .scan(root) }

    private static func groups(in tree: FolderTree, _ system: FilingSystem) -> [FilingGroup] {
        guard let depth = system.levels.firstIndex(of: .subject) else { return [] }
        func url(_ path: [String]) -> URL {
            path.reduce(system.root) { $0.appending(path: $1, directoryHint: .isDirectory) }
        }
        return tree.paths.filter { path in
            guard path.count == depth + 1 else { return false }
            guard let period = system.currentPeriod, let level = system.levels.firstIndex(of: .period), level < path.count
            else { return true }
            return path[level] == period
        }
        .map { subject in
            FilingGroup(url: url(subject),
                        folders: tree.paths.filter { $0.count == depth + 2 && $0.starts(with: subject) }.map(url))
        }
    }
}
