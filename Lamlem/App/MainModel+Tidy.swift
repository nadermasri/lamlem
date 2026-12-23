import Foundation
import LamlemCore

extension MainModel {
    /// The folder on the Clean up screen.
    var cleaningFolder: WatchedFolder? {
        folders.first { $0.id == cleaningID } ?? folders.first
    }

    /// Kept while the app runs, so coming back to a folder does not start over.
    func tidy(for folderID: String) -> Tidy {
        if let tidy = tidies[folderID] { return tidy }
        let tidy = Tidy(folderID: folderID)
        tidies[folderID] = tidy
        return tidy
    }

    /// Without looking inside, files that need it are marked and nothing slow happens.
    func tidyPlanner(lookingInside: Bool) -> Planner? {
        workspace.map { planner(in: $0, isPreview: !lookingInside) }
    }

    /// Files Lamlem put where they are. Undone changes are left out, since those files can be sorted again.
    func placedFiles() async -> PlacedFiles? {
        guard let workspace else { return nil }
        return PlacedFiles(records: await workspace.log.records, includingUndone: false)
    }

    func plan(_ url: URL, choosing action: LamlemCore.Action) async -> FilePlan? {
        guard let workspace else { return nil }
        return await planner(in: workspace).plan(url, choosing: action)
    }

    func usedFolder(_ folder: URL) {
        recentFolders = ([folder] + recentFolders.filter { $0 != folder }).prefix(5).map(\.self)
    }

    /// A few folders worth offering for a file, the best first.
    func guesses(for item: Tidy.Item) -> [(folder: URL, isNew: Bool)] {
        let words = [item.file.baseName, item.plan?.about ?? ""].joined(separator: " ")
        let others = learned.folders(like: words, count: 3) + recentFolders
        var guesses = item.suggestion.map { [$0] } ?? []
        for folder in others where !guesses.contains(where: { $0.folder.standardizedFileURL.path == folder.standardizedFileURL.path }) {
            if (library?.allowed ?? .all).contains(folder) { guesses.append((folder, false)) }
        }
        return Array(guesses.prefix(3))
    }

    // MARK: Kept files

    func keep(_ urls: [URL]) -> Bool {
        var changed = kept
        for url in urls { changed.add(url) }
        return saveKept(changed)
    }

    func keptCount(in items: [Tidy.Item]) -> Int { items.count { kept.contains($0.id) } }

    func askAgain(in folder: WatchedFolder) {
        var changed = kept
        changed.removeAll(in: folder.url)
        if saveKept(changed) { activity.filesArrived() }
    }

    func tidyKept(in folder: URL, present: [URL]) {
        var changed = kept
        changed.tidy(folder, present: present)
        if changed != kept { _ = saveKept(changed) }
    }

    private func saveKept(_ files: KeptFiles) -> Bool {
        do {
            try workspace?.kept.save(files)
            kept = files
            return true
        } catch {
            problem = .rulesNotSaved
            return false
        }
    }

    // MARK: New files

    /// Whether new files are sorted as they arrive. Otherwise they wait on the Clean up screen.
    func isAutomatic(_ folderID: String) -> Bool {
        preferences.automaticFolders?.contains(folderID) ?? false
    }

    func setAutomatic(_ folderID: String, _ isOn: Bool) {
        var ids = Set(preferences.automaticFolders ?? [])
        if isOn { ids.insert(folderID) } else { ids.remove(folderID) }
        preferences.automaticFolders = ids.sorted()
        if isOn { sortWaiting() }
    }

    /// Before this choice existed, folders with rules sorted new files, and they still do.
    func keepSortingAutomatically() {
        guard preferences.automaticFolders == nil else { return }
        preferences.automaticFolders = folders.filter { $0.rules.contains(where: \.isEnabled) }.map(\.id)
    }
}
