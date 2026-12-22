import Foundation
import Testing
@testable import LamlemCore

@Suite struct AccessTests {
    private func url(_ path: String) -> URL { URL(filePath: path, directoryHint: .isDirectory) }

    @Test func accessCoversOnlyWhatIsInside() {
        let allowed = AllowedFolders([url("/x/Documents")])
        #expect(allowed.contains(url("/x/Documents")))
        #expect(allowed.contains(url("/x/Documents/Invoices/2026")))
        #expect(!allowed.contains(url("/x/Documents2")))
        #expect(!allowed.contains(url("/x/Documents/../Secrets")))
        #expect(!allowed.contains(url("/x")))
        #expect(!AllowedFolders([]).contains(url("/x")))

        let rules = [Rule(name: "a", conditions: [], actions: [
            .copy(to: url("/x/Documents/A")), .move(to: url("/x/B")), .move(to: url("/x/B")), .moveToTrash
        ])]
        #expect(allowed.missing(for: rules) == [url("/x/B")])
        #expect(AllowedFolders.all.missing(for: rules).isEmpty)
    }

    @Test func rulesWaitForAccess() async throws {
        let setup = try Setup()
        let file = try setup.add("a.txt")
        let rules = [setup.rule([.move(to: setup.docs)]), setup.rule([.moveToTrash])]
        let before = setup.temp.snapshot()
        let plans = try await Planner(allowed: AllowedFolders([setup.inbox])).plan(folder: setup.inbox, rules: rules)
        #expect(plans.map(\.holdReason) == [.folderNotAllowed(setup.docs)])
        let report = try await setup.executor.run(plans, rules: rules, mode: .live)
        #expect(report.items.isEmpty)
        #expect(setup.temp.snapshot() == before)

        let allowed = try await Planner(allowed: AllowedFolders([setup.docs])).plan(files: [file], rules: rules)
        #expect(allowed.first?.steps.count == 1)
    }

    @Test func onlyTheGivenFilesArePlanned() async throws {
        let setup = try Setup()
        let new = try setup.add("new.txt")
        _ = try setup.add("old.txt")
        let plans = try await Planner().plan(files: [new], rules: [setup.rule([.moveToTrash])])
        #expect(plans.map(\.file) == [new])
    }

    @Test func filesPutBackByUndoAreNotNew() async throws {
        let setup = try Setup()
        let file = try setup.add("a.txt")
        let report = try await setup.run([.move(to: setup.docs)])
        let moved = setup.docs.appending(path: "a.txt")
        #expect(PlacedFiles(records: await setup.log.records).contains(moved))

        _ = try await setup.undoer.undo(run: report.runID)
        let placed = PlacedFiles(records: await setup.log.records)
        #expect(placed.contains(file))
        #expect(!placed.contains(moved))
        #expect(!PlacedFiles(records: await setup.log.records, includingUndone: false).contains(file))

        // A new download under the same name is new again.
        try FileManager.default.moveItem(at: file, to: setup.temp.url.appending(path: "kept.txt"))
        #expect(!placed.contains(try setup.add("a.txt")))
    }

    @Test func undoNamesTheFolderItNeeds() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        _ = try await setup.run([.copy(to: setup.docs), .move(to: setup.docs)])
        let records = await setup.log.records
        try #require(records.map(\.operation) == [.copy, .move])
        let onlyInbox = AllowedFolders([setup.inbox]), onlyDocs = AllowedFolders([setup.docs])
        func missing(_ allowed: AllowedFolders) -> [String?] {
            records.map { $0.folderMissingForUndo(allowed)?.lastPathComponent }
        }
        #expect(missing(onlyInbox) == ["Docs", "Docs"])
        #expect(missing(onlyDocs) == [nil, "Inbox"])
        #expect(missing(.all) == [nil, nil])
    }

    @Test func grantsAreSavedPrivately() throws {
        let temp = try TempFolder()
        let file = temp.url.appending(path: "folders.json")
        let store = GrantStore(url: file)
        #expect(try store.load().isEmpty)
        let grants = [FolderGrant(url: url("/x"), isWatched: true, bookmark: Data([1])),
                      FolderGrant(url: url("/y"), isWatched: false, bookmark: nil)]
        try store.save(grants)
        #expect(try store.load() == grants)
        let mode = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
    }

    @Test func fullPathsAreKept() {
        #expect(Destination.url(for: "/Volumes/Disk/A", in: url("/x"))?.path == "/Volumes/Disk/A")
        #expect(Destination.url(for: "A/B", in: url("/x"))?.path == "/x/A/B")
        #expect(Destination.url(for: "/a/../b", in: url("/x")) == nil)
    }
}
