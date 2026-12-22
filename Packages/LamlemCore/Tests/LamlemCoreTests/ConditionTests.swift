import Foundation
import Testing
@testable import LamlemCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)

private func matches(_ file: FileInfo, _ conditions: [Condition], mode: Rule.MatchMode = .all) async -> Bool {
    let rule = Rule(name: "t", matchMode: mode, conditions: conditions, actions: [.addTags(["x"])])
    var reservations = Reservations()
    let plan = await Planner(now: now).plan(file: file, rules: [rule], reservations: &reservations)
    return !plan.steps.isEmpty
}

@Suite struct ConditionTests {
    @Test func extensionAndKind() async {
        let file = makeInfo("Report.PDF")
        #expect(await matches(file, [.fileExtension([".pdf"])]))
        #expect(await matches(file, [.kind(.pdf)]))
        #expect(await !matches(file, [.kind(.image)]))
        #expect(await matches(makeInfo("Editor.dmg"), [.kind(.installer)]))
    }

    @Test func names() async {
        let file = makeInfo("Facture Électricité 2026.pdf")
        #expect(await matches(file, [.nameContains("electricite")]))
        #expect(await matches(file, [.nameMatches(#"\d{4}$"#)]))
        #expect(await !matches(file, [.nameContains("pdf")]))
    }

    @Test func ageAndSize() async {
        let file = makeInfo("a.zip", size: 2000, ageInDays: 20, now: now)
        #expect(await matches(file, [.olderThan(days: 14, since: .added)]))
        #expect(await !matches(file, [.newerThan(days: 14, since: .modified)]))
        #expect(await matches(file, [.largerThan(bytes: 1000), .smallerThan(bytes: 3000)]))
    }

    @Test func sourceDomainIncludesSubdomainsOnly() async {
        let file = makeInfo("a.pdf", sources: ["https://files.example.edu/a.pdf"])
        #expect(await matches(file, [.sourceDomain("example.edu")]))
        #expect(await !matches(file, [.sourceDomain("ample.edu")]))
        #expect(await matches(file, [.sourceURLContains("/a.pdf")]))
    }

    @Test func anyAndAll() async {
        let file = makeInfo("shot.png", screenshot: true)
        let conditions: [Condition] = [.isScreenshot, .nameContains("zzz")]
        #expect(await matches(file, conditions, mode: .any))
        #expect(await !matches(file, conditions, mode: .all))
    }

    @Test func emptyRuleMatchesNothing() async {
        #expect(await !matches(makeInfo("a.txt"), []))
    }
}
