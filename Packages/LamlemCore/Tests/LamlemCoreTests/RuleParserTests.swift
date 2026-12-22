import Foundation
import Testing
@testable import LamlemCore

private let home = URL(fileURLWithPath: "/nonexistent/home", isDirectory: true)

private func parse(_ text: String, reads: Bool = true) -> Rule? {
    RuleParser(base: home, canReadDocuments: reads).parse(text)
}

private func folder(_ path: String) -> URL { Destination.url(for: path, in: home)! }

@Suite struct RuleParserTests {
    @Test func theExampleSentence() {
        let text = "move PDF invoices to Documents/Invoices and rename them with the date"
        let rule = parse(text)
        #expect(rule?.name == "Invoices")
        #expect(rule?.conditions == [.documentType(.invoice), .kind(.pdf)])
        #expect(rule?.actions == [.rename(template: "{date} {name}"), .move(to: folder("Documents/Invoices"))])
        #expect(rule?.problem == nil)
        #expect(parse(text, reads: false)?.conditions == [.nameContains("invoice"), .kind(.pdf)])
    }

    @Test func otherSentences() {
        #expect(parse("Delete installers older than 2 weeks")?.conditions
            == [.olderThan(days: 14, since: .added), .kind(.installer)])
        #expect(parse("Delete installers older than 2 weeks")?.actions == [.moveToTrash])
        #expect(parse("copy photos bigger than 5 MB into the Big Pictures folder")?.actions
            == [.copy(to: folder("Big Pictures"))])
        #expect(parse("copy photos bigger than 5 MB into the Big Pictures folder")?.conditions
            == [.largerThan(bytes: 5_000_000), .kind(.image)])
        #expect(parse("tag files from github.com with Code")?.conditions == [.sourceDomain("github.com")])
        #expect(parse("Put screenshots in Pictures/Screenshots")?.conditions == [.isScreenshot])
        #expect(parse("move files named \"Trip\" to Travel, then tag them as Holiday")?.actions
            == [.addTags(["Holiday"]), .move(to: folder("Travel"))])
        #expect(parse("move .zip and .rar files to Archives")?.conditions == [.fileExtension(["zip", "rar"])])
        #expect(parse("rename receipts to \"{date} {vendor}\"")?.actions == [.rename(template: "{date} {vendor}")])
    }

    @Test func folderWordsAreNotConditions() {
        #expect(parse("move videos to Documents/Receipts")?.conditions == [.kind(.video)])
    }

    @Test func unclearTextIsNotGuessed() {
        #expect(parse("hello there") == nil)
        #expect(parse("delete everything")?.problem == .noConditions)
        #expect(parse("move pdfs to ../../Secrets")?.actions == [])
    }
}

@Suite struct RuleStoreTests {
    @Test func savesOrderAndKeepsADamagedFile() throws {
        let temp = try TempFolder()
        let url = temp.url.appending(path: "rules.json")
        let store = RuleStore(url: url)
        #expect(try store.load() == nil)

        let rules = ["downloads": ["b", "a"].map {
            Rule(name: $0, conditions: [.kind(.pdf)], actions: [.moveToTrash])
        }]
        try store.save(rules)
        #expect(try store.load() == rules)
        let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)

        try Data("not json".utf8).write(to: url)
        #expect(throws: (any Error).self) { try store.load() }
        #expect(temp.snapshot().count == 1)
        #expect(try store.load() == nil)
    }

    @Test func problemsAndTidying() {
        var rule = Rule(name: " x ", conditions: [.fileExtension([" .pdf", ""])], actions: [.moveToTrash])
        #expect(rule.tidied.conditions == [.fileExtension(["pdf"])])
        #expect(rule.tidied.name == "x")
        rule.actions = [.moveToTrash, .addTags(["a"])]
        #expect(rule.problem == .trashMustBeLast)
        rule.conditions = [.nameMatches("(")]
        #expect(rule.problem == .invalidPattern)
        rule.conditions = [.kind(.pdf)]
        rule.actions = [.rename(template: "{oops}")]
        #expect(rule.problem == .invalidTemplate)
    }

    @Test func countsFilesNotChanges() async throws {
        let setup = try Setup()
        _ = try setup.add("a.txt")
        _ = try setup.add("b.txt")
        _ = try await setup.run([.rename(template: "{name} x"), .copy(to: setup.temp.url.appending(path: "C")),
                                 .addTags(["t"]), .move(to: setup.docs)])
        let records = await setup.log.records
        #expect(Array(ActivityCounts.filesByRule(in: records, since: .distantPast).values) == [2])
        #expect(ActivityCounts.filesByRule(in: records, since: .distantFuture).isEmpty)
        let folder = try #require(records.first).source.deletingLastPathComponent()
        #expect(ActivityCounts.files(from: folder, in: records, since: .distantPast) == 2)
        #expect(ActivityCounts.files(from: setup.docs, in: records, since: .distantPast) == 0)
    }
}
