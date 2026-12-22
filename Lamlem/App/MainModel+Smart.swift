import Foundation
import LamlemCore
import LamlemIntelligence

extension MainModel {
    static let smartKey = "smart"

    var canSortByContent: Bool { workspace?.chooser != nil }

    func smartRule(in folderID: String) -> Rule? {
        folders.first { $0.id == folderID }?.rules.first(where: \.isSmart)
    }

    func shouldOfferSmartSorting(_ folder: WatchedFolder) -> Bool {
        canSortByContent && folder.access == .ready && folder.url.lastPathComponent == "Downloads"
            && smartRule(in: folder.id) == nil
            && !(preferences.dismissedSuggestions[folder.id] ?? []).contains(Self.smartKey)
    }

    func stopOfferingSmartSorting(_ folder: WatchedFolder) {
        preferences.dismissedSuggestions[folder.id, default: []].append(Self.smartKey)
    }

    /// Folders already in use for other things come first, so most people only have to tick them.
    func smartFolderOptions(for folder: WatchedFolder) -> [URL] {
        var options = smartRule(in: folder.id)?.smartSorting?.roots ?? []
        options += folders.compactMap { filingRule(in: $0.id)?.filingSystem?.root }
        if let library {
            options += library.entries.filter { !$0.grant.isWatched && $0.access == .ready }.map(\.url)
        } else {
            options += ["School", "Documents", "Pictures"].map { base.appending(path: $0, directoryHint: .isDirectory) }
        }
        var seen = Set([folder.url.standardizedFileURL.path])
        return options.filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    func rule(choosingIn roots: [URL], for folderID: String) -> Rule {
        let kinds: [FileKind] = [.pdf, .document, .presentation, .spreadsheet, .image, .video]
        var rule = smartRule(in: folderID) ?? Rule(
            name: String(localized: "Smart sorting"), matchMode: .any, conditions: kinds.map { .kind($0) }, actions: [])
        rule.actions = [.sortByContent(SmartSorting(roots: roots))]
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
