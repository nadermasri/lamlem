import Foundation
import Testing
@testable import LamlemCore

@Suite struct WaitingFilesTests {
    private func oldRule(_ kind: FileKind = .document) -> Rule {
        Rule(name: "Old", conditions: [.kind(kind), .olderThan(days: 14, since: .added)], actions: [.moveToTrash])
    }

    @Test func onlyFilesThatWillMatchWaitForAge() async throws {
        let setup = try Setup()
        let file = try setup.add("a.txt")
        let old = oldRule()
        var off = oldRule()
        off.isEnabled = false
        let rules = [old, off, oldRule(.image), setup.rule([.moveToTrash])]
        #expect(try await Planner().waitingForAge([file], rules: rules) == [file: [old.id]])
    }

    @Test func aFileMatchesOnceItIsOldEnough() async throws {
        let setup = try Setup()
        let file = try setup.add("a.txt")
        let now = try await Planner().plan(files: [file], rules: [oldRule()])
        #expect(now.map(\.outcome) == [.noMatch])
        let later = Planner(now: .now.addingTimeInterval(15 * 86_400))
        #expect(try await later.plan(files: [file], rules: [oldRule()]).first?.steps == [.moveToTrash(file)])
    }

    @Test func changedFilesAndRulesAreForgotten() throws {
        let setup = try Setup()
        let kept = try setup.add("kept.txt")
        let gone = try setup.add("gone.txt")
        let replaced = try setup.add("replaced.txt")
        let ruleGone = try setup.add("rule gone.txt")
        let rule = oldRule()
        var waiting = WaitingFiles()
        waiting.add([kept, gone, replaced], in: "f", ageRules: [rule.id])
        waiting.add([ruleGone], in: "f", ageRules: [UUID()])
        waiting.add([kept], in: "other")

        try FileManager.default.removeItem(at: gone)
        try FileManager.default.moveItem(at: replaced, to: setup.inbox.appending(path: "moved.txt"))
        _ = try setup.add("replaced.txt", "another file")
        waiting.tidy("f", rules: [rule])
        #expect(waiting.entries.map(\.url) == [kept, kept])
        waiting.keepFolders(["f"])
        #expect(waiting.entries.map(\.folderID) == ["f"])
    }

    @Test func waitingFilesAreSaved() throws {
        let setup = try Setup()
        let file = try setup.add("a.txt")
        let store = WaitingStore(url: setup.temp.url.appending(path: "waiting.json"))
        #expect(try store.load() == WaitingFiles())
        var waiting = WaitingFiles()
        waiting.add([file], in: "f")
        waiting.add([file], in: "f", ageRules: [UUID()])
        #expect(waiting.entries.count == 1)
        try store.save(waiting)
        #expect(try store.load() == waiting)
    }
}
