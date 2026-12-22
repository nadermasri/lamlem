import Foundation
import Testing
@testable import LamlemCore

@Suite struct StarterPackTests {
    private let home = URL(fileURLWithPath: "/nonexistent/home", isDirectory: true)

    private func rules(_ pack: StarterPack, reads: Bool = false, in base: URL? = nil) -> [Rule] {
        pack.rules(in: base ?? home, canReadDocuments: reads) { "\($0)" }
    }

    @Test(arguments: StarterPack.allCases) func rulesAreReadyToSave(_ pack: StarterPack) {
        for reads in [true, false] {
            let rules = rules(pack, reads: reads)
            #expect(!rules.isEmpty)
            #expect(rules.allSatisfy { $0.problem == nil && $0.pack == pack && $0.isEnabled })
            let needsReading = rules.flatMap(\.conditions).contains { if case .documentType = $0 { true } else { false } }
            #expect(reads || !needsReading)
        }
    }

    @Test func everyNameIsUsedOnce() {
        let names = StarterPack.allCases.flatMap { rules($0) }.map(\.name)
        #expect(names.sorted() == StarterPack.RuleName.allCases.map { "\($0)" }.sorted())
    }

    @Test func screenshotsStayAheadOfPhotos() {
        let own = Rule(name: "own", conditions: [.kind(.pdf)], actions: [.moveToTrash])
        var list = StarterPack.adding(rules(.media), to: [own])
        list = StarterPack.adding(rules(.screenshots), to: list)
        list = StarterPack.adding(rules(.student), to: list)
        #expect(list.map(\.pack) == [nil, .screenshots, .student, .student, .student, .media, .media])
    }

    @Test func rulesSavedBeforePacksStillLoad() throws {
        let rule = Rule(name: "old", conditions: [.kind(.pdf)], actions: [.moveToTrash])
        let data = try JSONEncoder().encode(rule)
        #expect(!String(decoding: data, as: UTF8.self).contains("pack"))
        #expect(try JSONDecoder().decode(Rule.self, from: data) == rule)
    }

    @Test func packsSortFilesTogether() async throws {
        let setup = try Setup()
        for name in ["March invoice.pdf", "code.zip", "beach.jpg", "clip.mov", "new.dmg", "notes.txt"] {
            _ = try setup.add(name)
        }
        let shot = try setup.add("Screenshot.png")
        let mark = try PropertyListSerialization.data(fromPropertyList: true, format: .binary, options: 0)
        _ = mark.withUnsafeBytes {
            setxattr(shot.path, "com.apple.metadata:kMDItemIsScreenCapture", $0.baseAddress, $0.count, 0, 0)
        }
        let base = setup.temp.url
        let all = StarterPack.allCases.reversed().reduce([Rule]()) {
            StarterPack.adding(rules($1, in: base), to: $0)
        }
        let plans = try await Planner().plan(folder: setup.inbox, rules: all)
        let moves = plans.reduce(into: [String: String]()) { result, plan in
            guard case .planned(_, let steps) = plan.outcome, case .move(_, let target) = steps.last else { return }
            result[plan.file.lastPathComponent] = Destination.path(of: target.deletingLastPathComponent(), in: base)
        }
        #expect(moves == [
            "March invoice.pdf": "Documents/Invoices", "code.zip": "Documents/Archives",
            "beach.jpg": "Pictures/Photos", "clip.mov": "Movies/Videos", "Screenshot.png": "Pictures/Screenshots"
        ])
    }
}
