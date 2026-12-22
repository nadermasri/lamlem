import Foundation
import LamlemCore

extension MainModel {
    var wantsWeeklySummary: Bool { preferences.wantsWeeklySummary }

    func setWeeklySummary(_ isOn: Bool) {
        // Starts counting now, so the first summary comes next Monday.
        if isOn { preferences.lastWeeklySummary = .now }
        preferences.wantsWeeklySummary = isOn
    }

    /// Says nothing in a week with nothing to say.
    func summarizeIfDue() async {
        guard preferences.wantsWeeklySummary, let notifications,
              WeeklySummary.isDue(last: preferences.lastWeeklySummary ?? .now) else { return }
        preferences.lastWeeklySummary = .now
        let sorted = activity.filesByRule(since: .now.addingTimeInterval(-7 * 86_400)).values.reduce(0, +)
        var fullest: (folder: WatchedFolder, files: Int)?
        for folder in folders where folder.access == .ready {
            let count = await plansForSorting(folder.id).count { if case .planned = $0.outcome { true } else { false } }
            if count > fullest?.files ?? 0 { fullest = (folder, count) }
        }
        guard sorted > 0 || fullest != nil else { return }
        await notifications.send(sorted: sorted, waiting: fullest.map { ($0.files, $0.folder.name, $0.folder.id) })
    }

    /// Opens the list of what would be sorted. Nothing moves until the user agrees.
    func cleanUp(_ folderID: String) {
        guard workspace != nil else {
            folderToCleanUp = folderID
            return
        }
        folderToCleanUp = nil
        guard !isShowingSheet, let folder = folders.first(where: { $0.id == folderID }) else { return }
        sidebarSelection = .folder(folderID)
        sorting = folder
    }
}
