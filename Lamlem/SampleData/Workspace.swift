import Foundation
import LamlemCore
import LamlemIntelligence

/// Sample folders inside the app's own container, rebuilt at each launch. Saved rules are kept.
/// Replaced by the user's folders once folder access is in place.
struct Workspace {
    let root: URL
    let log: ActionLog
    let undoer: Undoer
    let store: RuleStore
    let classifier: (any DocumentClassifying)?

    private let trash: SampleTrash

    /// Stands in for the Trash, so samples never land in the real one.
    private struct SampleTrash: Trashing {
        let folder: URL

        func trash(_ url: URL) throws -> URL? {
            let target = folder.appending(path: "\(UUID().uuidString)-\(url.lastPathComponent)")
            try FileManager.default.moveItem(at: url, to: target)
            return target
        }
    }

    init(isPreview: Bool) throws {
        let files = FileManager.default
        let support = try files.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true)
        let home = isPreview
            ? files.temporaryDirectory.appending(path: "Preview-\(UUID().uuidString)", directoryHint: .isDirectory)
            : support.appending(path: "Lamlem", directoryHint: .isDirectory)
        root = home.appending(path: "Sample files", directoryHint: .isDirectory)
        // Only ever the folder this app made for its own samples.
        if files.fileExists(atPath: root.path) { try files.removeItem(at: root) }

        let bin = root.appending(path: "Trash", directoryHint: .isDirectory)
        for name in ["Trash", "Downloads", "Desktop", "Screenshots"] {
            try files.createDirectory(at: root.appending(path: name, directoryHint: .isDirectory),
                                      withIntermediateDirectories: true)
        }
        trash = SampleTrash(folder: bin)
        log = try ActionLog(url: root.appending(path: "actions.jsonl"))
        undoer = Undoer(log: log, trash: trash)
        store = RuleStore(url: home.appending(path: "rules.json"))
        classifier = Intelligence.makeClassifier().map(CachingClassifier.init)
    }

    func folder(_ path: String) -> URL {
        root.appending(path: path, directoryHint: .isDirectory)
    }

    func seed(_ defaults: SampleRules) async throws {
        try SampleFiles.addSorted(to: self)
        try await sort("Desktop", [defaults.oldFiles], daysAgo: 1)
        // One file that moved on by itself, to show what undo says about it.
        try FileManager.default.moveItem(
            at: folder("Documents/Archive").appending(path: "todo.txt"), to: root.appending(path: "todo.txt"))
        try await sort("Downloads", [defaults.invoices, defaults.installers], daysAgo: 0)
        try SampleFiles.addWaiting(to: self)
    }

    private func sort(_ name: String, _ rules: [Rule], daysAgo: Double) async throws {
        let date = Date.now.addingTimeInterval(-daysAgo * 86_400)
        // Planning from two months ahead makes the samples old enough for rules about age.
        let plans = try await Planner(now: .now.addingTimeInterval(60 * 86_400)).plan(folder: folder(name), rules: rules)
        _ = try await Executor(log: log, trash: trash, now: { date }).run(plans, rules: rules, mode: .live)
    }
}
