import Foundation
import Testing
@testable import LamlemCore

@Suite struct PlannerTests {
    @Test func planningChangesNothing() async throws {
        let temp = try TempFolder()
        let target = try temp.folder("Archive")
        try temp.file("a.txt")
        try temp.file("b.txt")
        let before = temp.snapshot()

        let rules = [
            Rule(name: "r", conditions: [.fileExtension(["txt"])],
                 actions: [.rename(template: "{date} {name}"), .addTags(["t"]), .move(to: target)])
        ]
        let plans = try await Planner().plan(folder: temp.url, rules: rules)

        #expect(plans.count == 2)
        #expect(temp.snapshot() == before)
    }

    @Test func foldersLinksAndHiddenFilesAreSkipped() async throws {
        let temp = try TempFolder()
        _ = try temp.folder("Sub")
        let real = try temp.file("real.txt")
        try temp.file(".hidden.txt")
        try FileManager.default.createSymbolicLink(
            at: temp.url.appending(path: "link.txt"), withDestinationURL: real)

        let plans = try await Planner().plan(folder: temp.url, rules: [])
        #expect(plans.map { $0.file.lastPathComponent } == ["real.txt"])
    }

    @Test func existingFilesAreNeverReplaced() async throws {
        let temp = try TempFolder()
        let target = try temp.folder("Docs")
        try Data().write(to: target.appending(path: "a.txt"))
        try Data().write(to: target.appending(path: "A 2.txt"))
        try temp.file("a.txt")

        let rules = [Rule(name: "r", conditions: [.kind(.document)], actions: [.move(to: target)])]
        let plan = try #require(try await Planner().plan(folder: temp.url, rules: rules).first)

        guard case .move(_, let to) = plan.steps.first else { Issue.record("no move"); return }
        #expect(to.lastPathComponent == "a 3.txt")
    }

    @Test func filesInOneRunNeverShareAName() async throws {
        let temp = try TempFolder()
        try temp.file("a.txt")
        try temp.file("b.txt")

        let rules = [Rule(name: "r", conditions: [.fileExtension(["txt"])],
                          actions: [.rename(template: "note {counter}")])]
        let plans = try await Planner().plan(folder: temp.url, rules: rules)
        let names = plans.flatMap(\.steps).compactMap {
            if case .rename(_, let to) = $0 { to.lastPathComponent } else { nil }
        }
        #expect(names == ["note 1.txt", "note 2.txt"])
    }

    @Test func firstEnabledMatchingRuleWins() async throws {
        var disabled = Rule(name: "off", conditions: [.kind(.document)], actions: [.moveToTrash])
        disabled.isEnabled = false
        let first = Rule(name: "first", conditions: [.kind(.document)], actions: [.addTags(["1"])])
        let second = Rule(name: "second", conditions: [.kind(.document)], actions: [.addTags(["2"])])

        var reservations = Reservations()
        let file = makeInfo("a.txt")
        let plan = await Planner().plan(file: file, rules: [disabled, first, second], reservations: &reservations)
        #expect(plan.outcome == .planned(ruleID: first.id, steps: [.addTags(["1"], to: file.url)]))
    }

    @Test func nothingFollowsTrash() async {
        let rule = Rule(name: "r", conditions: [.kind(.document)], actions: [.moveToTrash, .addTags(["x"])])
        var reservations = Reservations()
        let plan = await Planner().plan(file: makeInfo("a.txt"), rules: [rule], reservations: &reservations)
        #expect(plan.holdReason == .invalidRule)
    }

    @Test func rulesSurviveSaving() throws {
        let rule = Rule(name: "r", conditions: [.documentType(.invoice), .olderThan(days: 3, since: .added)],
                        actions: [.move(to: URL(fileURLWithPath: "/tmp/x")), .moveToTrash])
        let decoded = try JSONDecoder().decode(Rule.self, from: JSONEncoder().encode(rule))
        #expect(decoded == rule)
    }
}
