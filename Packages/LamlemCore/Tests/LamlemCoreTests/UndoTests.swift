import Foundation
import Testing
@testable import LamlemCore

private extension Setup {
    func names(_ folder: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).sorted()
    }

    func undoLast() async throws -> UndoReport.Result? {
        let id = try #require(await log.records.last?.id)
        return try await undoer.undo(change: id).items.first?.result
    }
}

@Suite struct UndoTests {
    @Test func undoingARunPutsEverythingBack() async throws {
        let setup = try Setup()
        let a = try setup.add("a.txt", "one"), b = try setup.add("b.txt", "two")
        let report = try await setup.run(
            [.rename(template: "{name} final"), .addTags(["Work"]), .copy(to: setup.temp.url.appending(path: "Copies")),
             .move(to: setup.docs)])

        #expect(await setup.undoer.preview(run: report.runID).items.allSatisfy { $0.result == .wouldUndo })
        #expect(setup.names(setup.docs) == ["a final.txt", "b final.txt"])

        let undo = try await setup.undoer.undo(run: report.runID)
        #expect(undo.items.count == 8)
        #expect(!undo.hasFailures)
        #expect(setup.names(setup.inbox) == ["a.txt", "b.txt"])
        #expect(try read(a) == "one")
        #expect(try read(b) == "two")
        #expect(try FinderTags.read(a) == [])
        #expect(setup.names(setup.docs).isEmpty)
        #expect(setup.names(setup.temp.url.appending(path: "Copies")).isEmpty)
        #expect(try await setup.undoer.undo(run: report.runID).items.isEmpty)
    }

    @Test func trashedFileComesBackAndTheLogRemembers() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        _ = try await setup.run([.moveToTrash])
        #expect(try await setup.undoLast() == .undone)
        #expect(try read(source) == "hello")

        let reopened = try ActionLog(url: setup.temp.url.appending(path: "log/actions.jsonl"))
        #expect(await reopened.records == setup.log.records)
        #expect(try await setup.undoLast() == .failed(.alreadyUndone))
    }

    @Test func laterChangesToAFileComeFirst() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        _ = try await setup.run([.rename(template: "b"), .move(to: setup.docs)])
        let rename = try #require(await setup.log.records.first)

        #expect(await setup.undoer.problems()[rename.id] == .laterChangeFirst)
        #expect(try await setup.undoer.undo(change: rename.id).items.first?.result == .failed(.laterChangeFirst))
        #expect(try await setup.undoLast() == .undone)
        #expect(try await setup.undoer.undo(change: rename.id).items.first?.result == .undone)
        #expect(setup.names(setup.inbox) == ["a.txt"])
    }

    @Test func aFileMovedSinceIsReported() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        _ = try await setup.run([.move(to: setup.docs)])
        let elsewhere = setup.temp.url.appending(path: "elsewhere.txt")
        try FileManager.default.moveItem(at: setup.docs.appending(path: "a.txt"), to: elsewhere)
        #expect(try await setup.undoLast() == .failed(.fileMissing))
        #expect(await setup.log.records.first?.status == .done)

        try Data("different".utf8).write(to: setup.docs.appending(path: "a.txt"))
        #expect(try await setup.undoLast() == .failed(.fileChanged))
        #expect(try read(elsewhere) == "hello")
    }

    @Test func anEditedFileStillMovesBackButAnEditedCopyStays() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        _ = try await setup.run([.move(to: setup.docs)])
        try append(" world", to: setup.docs.appending(path: "a.txt"))
        #expect(try await setup.undoLast() == .undone)
        #expect(try read(source) == "hello world")

        _ = try await setup.run([.copy(to: setup.docs)])
        try append("!", to: setup.docs.appending(path: "a.txt"))
        #expect(try await setup.undoLast() == .failed(.fileChanged))
        #expect(try read(setup.docs.appending(path: "a.txt")) == "hello world!")
    }

    @Test func undoNeverReplacesAFileAndEarlierChangesFollow() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt", "mine")
        let report = try await setup.run([.rename(template: "b"), .move(to: setup.docs)])
        _ = try setup.add("b.txt", "newer b")
        _ = try setup.add("a.txt", "newer a")

        #expect(try await !setup.undoer.undo(run: report.runID).hasFailures)
        #expect(setup.names(setup.inbox) == ["a 2.txt", "a.txt", "b.txt"])
        #expect(try read(setup.inbox.appending(path: "a 2.txt")) == "mine")
        #expect(try read(setup.inbox.appending(path: "a.txt")) == "newer a")
    }

    @Test func tagsAddedByHandStay() async throws {
        let setup = try Setup()
        let source = try setup.add("a.txt")
        try FinderTags.write(["Before"], to: source)
        _ = try await setup.run([.addTags(["Auto"])])
        try FinderTags.write(["Before", "Auto", "After"], to: source)
        #expect(try await setup.undoLast() == .undone)
        #expect(try FinderTags.read(source) == ["Before", "After"])
    }

    @Test func aSecondRunOnTheSameFileComesFirst() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        let first = try await setup.run([.move(to: setup.docs)])
        let archive = setup.temp.url.appending(path: "Archive", directoryHint: .isDirectory)
        let rules = [setup.rule([.move(to: archive)])]
        let plans = try await Planner().plan(folder: setup.docs, rules: rules)
        // Same spelling of the path as the first run logged.
        let logged = try #require(await setup.log.records.first?.destination)
        #expect(plans.first?.file.lastPathComponent == logged.lastPathComponent)
        _ = try await setup.executor.run(plans, rules: rules, mode: .live)
        let undo = try await setup.undoer.undo(run: first.runID)
        #expect(undo.hasFailures)
        #expect(setup.names(archive) == ["a.txt"])
    }

    @Test func previewChangesNothing() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        let report = try await setup.run([.move(to: setup.docs)])
        let before = setup.temp.snapshot()
        _ = await setup.undoer.preview(run: report.runID)
        _ = await setup.undoer.problems()
        #expect(setup.temp.snapshot() == before)
    }

    @Test func timelineGroupsByDayNewestFirst() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        _ = try await setup.run([.addTags(["x"]), .move(to: setup.docs)])
        var records = await setup.log.records
        var older = records[0]
        older.id = UUID()
        older.runID = UUID()
        older.date = older.date.addingTimeInterval(-86_400 * 2)
        records.insert(older, at: 0)

        let days = ActivityTimeline.days(from: records)
        #expect(days.map { $0.runs.map(\.records.count) } == [[2], [1]])
        #expect(days[0].date > days[1].date)
    }

    private func append(_ text: String, to url: URL) throws {
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }
}
