import Foundation
import LamlemCore

extension MainModel {
    static let placesKey = "places"

    var canSortByContent: Bool { workspace?.chooser != nil }

    /// The folders where the user's things live. Every folder that is cleaned up shares them.
    var places: [URL] {
        var seen: Set<String> = []
        return folders.flatMap { smartRule(in: $0.id)?.smartSorting?.roots ?? [] }
            .filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    func smartRule(in folderID: String) -> Rule? {
        folders.first { $0.id == folderID }?.rules.first(where: \.isSmart)
    }

    /// Asks macOS once for all of them. Sample folders need no permission.
    func addPlaces() async {
        guard let library else {
            return await setPlaces(["School", "Documents", "Pictures"].map { base.appending(path: $0, directoryHint: .isDirectory) })
        }
        let chosen = await FolderPicker.chooseSeveral(
            startingAt: base, message: String(localized: "Choose the folders where your things live. Hold Command to choose several."))
        guard !chosen.isEmpty else { return }
        for folder in chosen where !library.allowed.contains(folder) {
            do { try library.allow(folder, isWatched: false) } catch { return problem = .folderNotSaved }
        }
        foldersChanged()
        let known = places
        await setPlaces(known + chosen.filter { new in !known.contains { $0.standardizedFileURL.path == new.standardizedFileURL.path } })
    }

    func removePlace(_ url: URL) async {
        await setPlaces(places.filter { $0.standardizedFileURL.path != url.standardizedFileURL.path })
    }

    /// Looking inside files needs Apple Intelligence. Course names are also matched without it.
    func setPlaces(_ new: [URL]) async {
        let removed = places.filter { !new.contains($0) }
        var clear: FilingSystem?
        for place in new where clear == nil {
            let system = FilingSystem.guess(root: place, tree: await Self.scan(place))
            if system.isClear { clear = system }
        }
        for folder in folders {
            let own = new.filter { $0.standardizedFileURL.path != folder.url.standardizedFileURL.path }
            removeRules(in: folder.id) { $0.filingSystem.map { removed.contains($0.root) } ?? false || own.isEmpty && $0.isSmart }
            guard !own.isEmpty else { continue }
            guard savePlacing(rule(choosingIn: own, for: folder.id), in: folder.id) else { return }
            if let clear, own.contains(clear.root), filingRule(in: folder.id) == nil {
                _ = savePlacing(rule(filingInto: clear, in: folder.id), in: folder.id)
            }
        }
    }

    private func rule(choosingIn roots: [URL], for folderID: String) -> Rule {
        let kinds: [FileKind] = [.pdf, .document, .presentation, .spreadsheet, .image, .video]
        var rule = smartRule(in: folderID) ?? Rule(
            name: String(localized: "Smart sorting"), matchMode: .any, conditions: kinds.map { .kind($0) }, actions: [])
        rule.actions = [.sortByContent(SmartSorting(roots: roots))]
        rule.isEnabled = true
        return rule
    }

    func learn(_ lessons: [(about: String, folder: URL)]) {
        guard !lessons.isEmpty else { return }
        for lesson in lessons { learned.add(about: lesson.about, folder: lesson.folder) }
        try? workspace?.learned.save(learned)
    }

    func forgetLearned() {
        learned = LearnedChoices()
        try? workspace?.learned.save(learned)
    }
}
