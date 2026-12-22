import Foundation
import LamlemCore

/// Throwaway files in the app's own temporary folder, sorted by the real engine.
/// Replaced by the user's folders once access and rules are in place.
struct DemoWorkspace {
    let log: ActionLog
    let undoer: Undoer

    private struct DemoTrash: Trashing {
        let folder: URL

        func trash(_ url: URL) throws -> URL? {
            let target = folder.appending(path: "\(UUID().uuidString)-\(url.lastPathComponent)")
            try FileManager.default.moveItem(at: url, to: target)
            return target
        }
    }

    static func make() async throws -> DemoWorkspace {
        let files = FileManager.default
        let root = files.temporaryDirectory.appending(path: "LamlemDemo/\(UUID().uuidString)", directoryHint: .isDirectory)
        let inbox = root.appending(path: "Downloads", directoryHint: .isDirectory)
        let bin = root.appending(path: "Trash", directoryHint: .isDirectory)
        for folder in [inbox, bin] { try files.createDirectory(at: folder, withIntermediateDirectories: true) }

        let trash = DemoTrash(folder: bin)
        let log = try ActionLog(url: root.appending(path: "actions.jsonl"))
        func folder(_ name: String) -> URL { root.appending(path: name, directoryHint: .isDirectory) }
        func sort(_ names: [String], _ rules: [Rule], at date: Date) async throws {
            for name in names { try Data(name.utf8).write(to: inbox.appending(path: name)) }
            let plans = try await Planner().plan(folder: inbox, rules: rules)
            _ = try await Executor(log: log, trash: trash, now: { date }).run(plans, rules: rules, mode: .live)
        }

        let archive = Rule(name: String(localized: "Tidy old files"), conditions: [.fileExtension(["txt"])],
                           actions: [.move(to: folder("Archive"))])
        let invoices = Rule(name: String(localized: "Invoices"), conditions: [.nameContains("invoice")],
                            actions: [.rename(template: "{date} {name}"), .move(to: folder("Invoices"))])
        let installers = Rule(name: String(localized: "Old installers"), conditions: [.kind(.installer)],
                              actions: [.moveToTrash])
        let photos = Rule(name: String(localized: "Photos"), conditions: [.kind(.image)],
                          actions: [.addTags(["Trip"]), .copy(to: folder("Pictures"))])

        try await sort(["notes.txt", "todo.txt"], [archive], at: .now.addingTimeInterval(-86_400))
        try files.moveItem(at: folder("Archive").appending(path: "todo.txt"), to: root.appending(path: "todo.txt"))
        try await sort(["beach.jpg"], [photos], at: .now.addingTimeInterval(-120))
        try await sort(["invoice-0042.pdf", "Editor-2.1.dmg"], [invoices, installers], at: .now)
        return DemoWorkspace(log: log, undoer: Undoer(log: log, trash: trash))
    }
}
