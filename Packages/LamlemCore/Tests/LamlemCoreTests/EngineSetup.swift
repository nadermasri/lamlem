import Foundation
@testable import LamlemCore

/// Stands in for the Trash inside the test's own folder.
struct FolderTrash: Trashing {
    let folder: URL

    func trash(_ url: URL) throws -> URL? {
        let target = folder.appending(path: UUID().uuidString + "-" + url.lastPathComponent)
        try FileManager.default.moveItem(at: url, to: target)
        return target
    }
}

struct Setup {
    let temp = try! TempFolder()
    let inbox: URL
    let docs: URL
    let log: ActionLog
    let executor: Executor
    let undoer: Undoer

    init() throws {
        inbox = try temp.folder("Inbox")
        docs = temp.url.appending(path: "Docs", directoryHint: .isDirectory)
        log = try ActionLog(url: temp.url.appending(path: "log/actions.jsonl"))
        let trash = FolderTrash(folder: try temp.folder("Trash"))
        executor = Executor(log: log, trash: trash)
        undoer = Undoer(log: log, trash: trash)
    }

    func add(_ name: String, _ text: String = "hello") throws -> URL {
        let url = inbox.appending(path: name)
        try Data(text.utf8).write(to: url)
        return url
    }

    func rule(_ actions: [LamlemCore.Action]) -> Rule {
        Rule(name: "Test rule", conditions: [.kind(.document)], actions: actions)
    }

    func run(_ actions: [LamlemCore.Action], mode: Executor.Mode = .live,
             beforeRunning: () throws -> Void = {}) async throws -> RunReport {
        let rules = [rule(actions)]
        let plans = try await Planner().plan(folder: inbox, rules: rules)
        try beforeRunning()
        return try await executor.run(plans, rules: rules, mode: mode)
    }
}

func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }
