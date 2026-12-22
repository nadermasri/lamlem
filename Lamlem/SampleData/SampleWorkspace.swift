import Foundation
import LamlemCore

/// Sample folders inside the app's own container, rebuilt each time. Used by previews and,
/// in debug builds, with the launch argument `-sampleFiles YES`.
extension Workspace {
    /// Stands in for the Trash, so samples never land in the real one.
    private struct SampleTrash: Trashing {
        let folder: URL

        func trash(_ url: URL) throws -> URL? {
            let target = folder.appending(path: "\(UUID().uuidString)-\(url.lastPathComponent)")
            try FileManager.default.moveItem(at: url, to: target)
            return target
        }
    }

    static func sample(isPreview: Bool) throws -> Workspace {
        let files = FileManager.default
        let home = isPreview
            ? files.temporaryDirectory.appending(path: "Preview-\(UUID().uuidString)", directoryHint: .isDirectory)
            : try supportFolder()
        let root = home.appending(path: "Sample files", directoryHint: .isDirectory)
        // Only ever the folder this app made for its own samples.
        if files.fileExists(atPath: root.path) { try files.removeItem(at: root) }
        for name in ["Trash", "Downloads", "Desktop", "Screenshots"] {
            try files.createDirectory(at: root.appending(path: name, directoryHint: .isDirectory),
                                      withIntermediateDirectories: true)
        }
        return try Workspace(
            base: root, isSample: true, log: root.appending(path: "actions.jsonl"),
            rules: home.appending(path: "rules.json"),
            trash: SampleTrash(folder: root.appending(path: "Trash", directoryHint: .isDirectory)))
    }

    func folder(_ path: String) -> URL {
        base.appending(path: path, directoryHint: .isDirectory)
    }

    func sampleFolders(_ defaults: SampleRules) -> [WatchedFolder] {
        [
            WatchedFolder(
                id: "downloads", name: String(localized: "Downloads"), symbol: "arrow.down.circle",
                url: folder("Downloads"), rules: [defaults.invoices, defaults.installers, defaults.photos],
                suggestion: .init(message: "You often download slides named “Lecture”. Keep them together?",
                                  rule: defaults.lectures)),
            WatchedFolder(id: "desktop", name: String(localized: "Desktop"), symbol: "menubar.dock.rectangle",
                          url: folder("Desktop"), rules: [defaults.oldFiles]),
            WatchedFolder(id: "screenshots", name: String(localized: "Screenshots"), symbol: "camera.viewfinder",
                          url: folder("Screenshots"))
        ]
    }

    func seed(_ defaults: SampleRules) async throws {
        try SampleFiles.addSorted(to: self)
        try await sort("Desktop", [defaults.oldFiles], daysAgo: 1)
        // One file that moved on by itself, to show what undo says about it.
        try FileManager.default.moveItem(
            at: folder("Documents/Archive").appending(path: "todo.txt"), to: base.appending(path: "todo.txt"))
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
