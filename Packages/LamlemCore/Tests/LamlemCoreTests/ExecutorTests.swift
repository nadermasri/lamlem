import Foundation
import Testing
@testable import LamlemCore

/// Stands in for the Trash inside the test's own folder.
private struct FolderTrash: Trashing {
    let folder: URL

    func trash(_ url: URL) throws -> URL? {
        let target = folder.appending(path: UUID().uuidString + "-" + url.lastPathComponent)
        try FileManager.default.moveItem(at: url, to: target)
        return target
    }
}

private struct Setup {
    let temp = try! TempFolder()
    let inbox: URL
    let docs: URL
    let log: ActionLog
    let executor: Executor

    init() throws {
        inbox = try temp.folder("Inbox")
        docs = temp.url.appending(path: "Docs", directoryHint: .isDirectory)
        log = try ActionLog(url: temp.url.appending(path: "log/actions.jsonl"))
        executor = Executor(log: log, trash: FolderTrash(folder: try temp.folder("Trash")))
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

private func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }

@Suite struct ExecutorTests {
    @Test func dryRunChangesAndLogsNothing() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        let before = setup.temp.snapshot()
        let report = try await setup.run([.move(to: setup.docs), .moveToTrash], mode: .dryRun)
        #expect(report.items.count == 1)
        #expect(setup.temp.snapshot() == before)
        #expect(await setup.log.records.isEmpty)
    }

    @Test func renamesTagsAndMovesInOrder() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        let report = try await setup.run(
            [.rename(template: "{name} final"), .addTags(["Work"]), .move(to: setup.docs)])

        let result = setup.docs.appending(path: "a final.txt")
        #expect(report.items.first?.result == .done)
        #expect(report.items.first?.finalURL?.path == result.path)
        #expect(try FinderTags.read(result) == ["Work"])

        let records = await setup.log.records
        #expect(records.map(\.operation) == [.rename, .addTags, .move])
        #expect(records.allSatisfy { $0.status == .done && $0.runID == report.runID })
        #expect(records.last?.identity == FileIdentity.of(result))
    }

    @Test func aFileThatAppearsAfterPlanningIsNotReplaced() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt", "new")
        let taken = setup.docs.appending(path: "a.txt")
        let report = try await setup.run([.move(to: setup.docs)]) {
            try FileManager.default.createDirectory(at: setup.docs, withIntermediateDirectories: true)
            try Data("old".utf8).write(to: taken)
        }
        #expect(try read(taken) == "old")
        #expect(report.items.first?.finalURL?.lastPathComponent == "a 2.txt")
        #expect(try read(setup.docs.appending(path: "a 2.txt")) == "new")
        #expect(await setup.log.records.first?.destination?.lastPathComponent == "a 2.txt")
    }

    @Test func aNameChosenDuringRenameIsKeptWhenMoving() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt", "mine")
        let report = try await setup.run([.rename(template: "b"), .move(to: setup.docs)]) {
            try Data("other".utf8).write(to: setup.inbox.appending(path: "b.txt"))
        }
        #expect(report.items.first?.finalURL?.lastPathComponent == "b 2.txt")
        #expect(try read(setup.inbox.appending(path: "b.txt")) == "other")
    }

    @Test func changedOrMissingFilesAreLeftAlone() async throws {
        let setup = try Setup()
        let changed = try setup.add("a.txt")
        let missing = try setup.add("b.txt")
        let report = try await setup.run([.moveToTrash]) {
            try Data("edited since".utf8).write(to: changed)
            try FileManager.default.removeItem(at: missing)
        }
        #expect(report.items.map(\.result) == [.failed(.fileChanged), .failed(.fileMissing)])
        #expect(try read(changed) == "edited since")
        #expect(await setup.log.records.isEmpty)
    }

    @Test func copyKeepsTheOriginal() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        _ = try await setup.run([.copy(to: setup.docs)])
        #expect(try read(source) == "hello")
        #expect(try read(setup.docs.appending(path: "a.txt")) == "hello")
        #expect(try FileManager.default.contentsOfDirectory(atPath: setup.docs.path) == ["a.txt"])
    }

    @Test func trashedFilesCanBeFoundAgain() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        _ = try await setup.run([.moveToTrash])
        let record = try #require(await setup.log.records.first)
        #expect(record.source.pathComponents.suffix(3) == source.pathComponents.suffix(3))
        #expect(try read(#require(record.destination)) == "hello")
    }

    @Test func existingTagsAreKeptAndLogged() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        try FinderTags.write(["Mine"], to: source)
        _ = try await setup.run([.addTags(["Mine", "New"])])
        #expect(try FinderTags.read(source) == ["Mine", "New"])
        #expect(await setup.log.records.first?.previousTags == ["Mine"])
    }

    @Test func aFolderThatCannotBeWrittenIsReported() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        let locked = try setup.temp.folder("Locked")
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: locked.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path) }

        let report = try await setup.run([.move(to: locked), .addTags(["x"])])
        #expect(report.items.first?.result == .failed(.notPermitted))
        #expect(try read(source) == "hello")
        #expect(await setup.log.records.map(\.status) == [.failed(.notPermitted)])
    }

    @Test func changingOnlyCaseWorks() throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        let mover = FileMover(trash: FolderTrash(folder: setup.temp.url))
        _ = try mover.move(source, to: setup.inbox.appending(path: "A.txt"))
        #expect(try FileManager.default.contentsOfDirectory(atPath: setup.inbox.path) == ["A.txt"])
    }

    @Test func aFailedMoveToAnotherDiskLeavesOnlyTheOriginal() throws {
        struct NoTrash: Trashing {
            func trash(_ url: URL) throws -> URL? { throw ActionFailure.notPermitted }
        }
        let setup = try Setup()
        let source = try setup.add("a.txt")
        let target = try setup.temp.folder("Other").appending(path: "a.txt")
        #expect(throws: ActionFailure.notPermitted) {
            try FileMover(trash: NoTrash()).moveAcrossVolumes(source, to: target)
        }
        #expect(try read(source) == "hello")
        #expect(!FileManager.default.fileExists(atPath: target.path))
    }

    /// Set LAMLEM_OTHER_VOLUME to a folder on another disk to run this.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["LAMLEM_OTHER_VOLUME"] != nil))
    func movingToAnotherDiskTrashesTheOriginal() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        let other = URL(fileURLWithPath: ProcessInfo.processInfo.environment["LAMLEM_OTHER_VOLUME"]!)
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let report = try await setup.run([.move(to: other)])
        #expect(report.items.first?.result == .done)
        #expect(try read(other.appending(path: "a.txt")) == "hello")
        let trashed = try FileManager.default.contentsOfDirectory(
            atPath: setup.temp.url.appending(path: "Trash").path)
        #expect(trashed.count == 1)
    }

    /// The only test that uses the real Trash. It takes its own file back out.
    @Test func systemTrashReportsWhereTheFileWent() throws {
        let setup = try Setup()
        let source = try setup.add("lamlem-test-\(UUID().uuidString).txt")
        let trashed = try #require(try SystemTrash().trash(source))
        #expect(!FileManager.default.fileExists(atPath: source.path))
        try FileManager.default.moveItem(at: trashed, to: source)
        #expect(try read(source) == "hello")
    }
}
