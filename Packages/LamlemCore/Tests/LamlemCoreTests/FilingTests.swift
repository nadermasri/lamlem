import Foundation
import Testing
@testable import LamlemCore

@Suite struct FilingTests {
    private static let folders = [
        "Fall 2025/CS 201 Data Structures/Lectures", "Fall 2025/CS 201 Data Structures/Sample exams",
        "Fall 2026/CS 201 Data Structures/Lectures", "Fall 2026/CS 201 Data Structures/Sample exams",
        "Fall 2026/CS 201 Data Structures/Assignments", "Fall 2026/MATH 218 Linear Algebra/Lectures",
        "Fall 2026/MATH 218 Linear Algebra/Homework", "Fall 2026/History/Lectures"
    ]

    private func school(_ setup: Setup) throws -> URL {
        for path in Self.folders { _ = try setup.temp.folder("School/" + path) }
        return setup.temp.url.appending(path: "School", directoryHint: .isDirectory)
    }

    private func system(_ setup: Setup) throws -> FilingSystem {
        let root = try school(setup)
        return .guess(root: root, tree: .scan(root))
    }

    private func rule(_ system: FilingSystem) -> Rule {
        Rule(name: "My folders", matchMode: .any, conditions: [.kind(.pdf), .kind(.document)], actions: [.file(system)])
    }

    /// The folder below School, or nil if the file stays.
    private func place(_ name: String, text: String? = nil, in setup: Setup, _ system: FilingSystem) async throws -> String? {
        let file = try text.map { try setup.temp.pdf("Inbox/" + name, text: $0) } ?? setup.add(name)
        let plan = try await Planner().plan(files: [file], rules: [rule(system)]).first
        guard case .move(_, let target) = plan?.steps.first else { return nil }
        return Destination.path(of: target.deletingLastPathComponent(), in: system.root)
    }

    @Test func levelsAreGuessed() throws {
        let setup = try Setup()
        let system = try system(setup)
        #expect(system.levels == [.period, .subject, .type])
        #expect(system.currentPeriod == "Fall 2026")
    }

    @Test func theNewestSemesterIsPicked() {
        #expect(FilingSystem.newest(of: ["Fall 2025", "Fall 2026", "Spring 2026"]) == "Fall 2026")
        #expect(FilingSystem.newest(of: ["2025-2026 Fall", "2025-2026 Spring"]) == "2025-2026 Spring")
        #expect(FilingSystem.newest(of: ["Semester 1", "Semester 2", "Semester 10"]) == "Semester 10")
        #expect(FilingSystem.newest(of: []) == nil)
    }

    @Test func plainCoursesWork() throws {
        let tree = FolderTree(paths: [["Biology"], ["Chemistry"], ["Biology", "Week 1"], ["Chemistry", "Week 1"]])
        #expect(FilingSystem.guess(root: URL(filePath: "/nonexistent"), tree: tree).levels == [.subject])
    }

    @Test func namesLeadToTheRightFolder() async throws {
        let setup = try Setup()
        let system = try system(setup)
        #expect(try await place("cs201_lecture4.txt", in: setup, system) == "Fall 2026/CS 201 Data Structures/Lectures")
        #expect(try await place("CS-201 midterm 2024.txt", in: setup, system) == "Fall 2026/CS 201 Data Structures/Sample exams")
        #expect(try await place("Linear Algebra HW3.txt", in: setup, system) == "Fall 2026/MATH 218 Linear Algebra/Homework")
        #expect(try await place("History slides.txt", in: setup, system) == "Fall 2026/History/Lectures")
    }

    @Test func aMissingFolderIsNamedAsInOtherCourses() async throws {
        let setup = try Setup()
        let system = try system(setup)
        #expect(try await place("History quiz.txt", in: setup, system) == "Fall 2026/History/Sample exams")
    }

    @Test func pdfTextHelpsWhenTheNameSaysNothing() async throws {
        let setup = try Setup()
        let system = try system(setup)
        let text = "Assignment 2\nMATH 218\nDue Friday"
        #expect(try await place("scan0001.pdf", text: text, in: setup, system) == "Fall 2026/MATH 218 Linear Algebra/Homework")
    }

    @Test func unsureFilesAreHeldAndOthersPassOn() async throws {
        let setup = try Setup()
        let system = try system(setup)
        let unclear = try setup.add("cs 201 stuff.txt")
        let unrelated = try setup.add("groceries.txt")
        let both = try setup.add("CS 201 and MATH 218 lecture.txt")
        let next = Rule(name: "Next", conditions: [.kind(.document)], actions: [.addTags(["x"])])
        let plans = try await Planner().plan(files: [unclear, unrelated, both], rules: [rule(system), next])
        #expect(plans[0].holdReason == .needsFolder(subject: "CS 201 Data Structures"))
        #expect(plans[1].steps == [.addTags(["x"], to: unrelated)])
        #expect(plans[2].steps == [.addTags(["x"], to: both)])
    }

    @Test func similarCodesAreNotMixedUp() async throws {
        let setup = try Setup()
        let system = try system(setup)
        #expect(try await place("cs2010 lecture.txt", in: setup, system) == nil)
        #expect(try await place("prehistory lecture.txt", in: setup, system) == nil)
    }

    @Test func accessToTheRootIsNeeded() async throws {
        let setup = try Setup()
        let system = try system(setup)
        #expect(AllowedFolders([setup.inbox]).missing(for: [rule(system)]) == [system.root])
        let file = try setup.add("cs201 lecture.txt")
        let plan = try await Planner(allowed: AllowedFolders([setup.inbox])).plan(files: [file], rules: [rule(system)]).first
        #expect(plan?.holdReason == .folderNotAllowed(system.root))
    }

    @Test func filingSavesAndPlansWithoutChangingAnything() async throws {
        let setup = try Setup()
        let rule = rule(try system(setup))
        #expect(try JSONDecoder().decode(Rule.self, from: JSONEncoder().encode(rule)) == rule)
        let file = try setup.add("cs201 lecture.txt")
        let before = setup.temp.snapshot()
        let plans = try await Planner().plan(files: [file], rules: [rule])
        #expect(setup.temp.snapshot() == before)
        let report = try await setup.executor.run(plans, rules: [rule], mode: .live)
        #expect(report.items.first?.finalURL?.path.contains("Fall 2026/CS 201 Data Structures/Lectures") == true)
        _ = try await setup.undoer.undo(run: report.runID)
        #expect(FileManager.default.fileExists(atPath: file.path))
    }

    @Test func choicesMadeByHandCanBeUndone() async throws {
        let setup = try Setup()
        let file = try setup.add("Screenshot.txt")
        let plan = try #require(await Planner().plan(file, choosing: .moveToTrash))
        let report = try await setup.executor.run([plan], rules: [.byHand(name: "Chosen by you")], mode: .live)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(await setup.log.records.last?.ruleName == "Chosen by you")
        _ = try await setup.undoer.undo(run: report.runID)
        #expect(try read(file) == "hello")
    }
}
