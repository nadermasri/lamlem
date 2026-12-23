import Foundation
import Testing
@testable import LamlemCore

struct TidyingTests {
    private func infos(_ urls: [URL]) -> [FileInfo] { urls.compactMap(FileInspector.inspect) }

    @Test func findsExactCopiesAndKeepsTheOriginal() async throws {
        let temp = try TempFolder()
        let copy = try temp.file("report (1).pdf", bytes: 50)
        let original = try temp.file("report.pdf", bytes: 50)
        let other = try temp.file("other.pdf", bytes: 51)
        let different = temp.url.appending(path: "same size.pdf")
        try Data(repeating: 0x42, count: 50).write(to: different)
        let before = temp.snapshot()

        let copies = await CopyFinder().copies(among: infos([copy, original, other, different]))
        #expect(copies == [copy: original])
        #expect(temp.snapshot() == before)
    }

    @Test func emptyFilesAndLinksToTheSameFileAreNotCopies() async throws {
        let temp = try TempFolder()
        let empty = [try temp.file("a.txt", bytes: 0), try temp.file("b.txt", bytes: 0)]
        let first = try temp.file("c.txt", bytes: 9)
        let link = temp.url.appending(path: "d.txt")
        try FileManager.default.linkItem(at: first, to: link)
        #expect(await CopyFinder().copies(among: infos(empty + [first, link])).isEmpty)
    }

    @Test func checksCopiesAgainBeforeTrashing() throws {
        let temp = try TempFolder()
        let original = try temp.file("a.txt", bytes: 9), copy = try temp.file("b.txt", bytes: 9)
        #expect(CopyFinder.isStillCopy(copy, of: original))
        try Data(repeating: 0x43, count: 9).write(to: original)
        #expect(!CopyFinder.isStillCopy(copy, of: original))
        #expect(!CopyFinder.isStillCopy(copy, of: temp.url.appending(path: "gone.txt")))
    }

    @Test(arguments: [("report (1)", 2), ("report(1)", 2), ("report copy", 2), ("report copy 2", 2), ("report-2", 1),
                      ("Lecture 5", 1), ("Lecture 5 (1)", 2), ("report", 0), ("photocopy", 0), ("Budget 2026", 0)])
    func recognizesNamesOfCopies(name: String, mark: Int) {
        #expect(CopyFinder.copyMark(name) == mark)
    }

    @Test func keepsTheProperNameEvenIfItArrivedLater() async throws {
        let temp = try TempFolder()
        let copy = try temp.file("Lecture 5 (1).pdf", bytes: 50)
        let original = try temp.file("Lecture 5.pdf", bytes: 50)
        var files = infos([copy, original])
        files[0].added = .distantPast
        #expect(await CopyFinder().copies(among: files) == [copy: original])
    }

    @Test func remembersKeptFilesButNotTheirReplacements() throws {
        let temp = try TempFolder()
        let kept = try temp.file("a.txt"), other = try temp.file("b.txt")
        var files = KeptFiles()
        files.add(kept)
        let store = KeptFilesStore(url: temp.url.appending(path: "records/kept.json"))
        try store.save(files)
        files = try #require(try store.load())
        #expect(files.contains(kept) && !files.contains(other))

        try FileManager.default.moveItem(at: kept, to: temp.url.appending(path: "moved.txt"))
        try temp.file("a.txt")
        #expect(!files.contains(kept))
    }

    @Test func forgetsKeptFilesOfOneFolderOnly() throws {
        let temp = try TempFolder()
        _ = try temp.folder("One"); _ = try temp.folder("Two")
        let one = try temp.file("One/a.txt"), two = try temp.file("Two/a.txt")
        var files = KeptFiles()
        files.add(one); files.add(two)
        files.tidy(temp.url.appending(path: "One"), present: [one])
        #expect(files.contains(one))
        files.removeAll(in: temp.url.appending(path: "One", directoryHint: .isDirectory))
        #expect(!files.contains(one) && files.contains(two))
    }

    private func plan(_ outcome: FilePlan.Outcome) -> FilePlan {
        FilePlan(file: URL(filePath: "/home/Downloads/a.pdf"), identity: nil, outcome: outcome)
    }

    private func moving(to path: String) -> FilePlan {
        plan(.planned(ruleID: UUID(), steps: [.move(from: URL(filePath: "/home/Downloads/a.pdf"), to: URL(filePath: path))]))
    }

    @Test(arguments: [("/home/School/Fall 2026/CS 201/Lectures/a.pdf", "/home/School/Fall 2026/CS 201"),
                      ("/home/School/Fall 2026/CS 201/a.pdf", "/home/School/Fall 2026/CS 201"),
                      ("/home/School/Projects/a.pdf", "/home/School/Projects"),
                      ("/home/Elsewhere/CS 201/Lectures/a.pdf", "/home/Elsewhere/CS 201/Lectures")])
    func groupsByCourse(target: String, folder: String) throws {
        let kind = moving(to: target).tidyKind(places: [URL(filePath: "/home/School", directoryHint: .isDirectory)])
        guard case .folder(let url) = kind else { Issue.record("not a folder"); return }
        #expect(url.standardizedFileURL.path == folder)
    }

    @Test func groupsTheRest() {
        let file = URL(filePath: "/home/Downloads/a.pdf"), new = URL(filePath: "/home/Documents/Recipes")
        #expect(plan(.planned(ruleID: UUID(), steps: [.moveToTrash(file)])).tidyKind(places: []) == .trash)
        #expect(plan(.planned(ruleID: UUID(), steps: [.addTags(["x"], to: file)])).tidyKind(places: []) == .changes)
        #expect(plan(.held(ruleID: UUID(), reason: .suggestsFolder(new, isNew: true))).tidyKind(places: []) == .newFolder(new))
        #expect(plan(.held(ruleID: UUID(), reason: .suggestsFolder(new, isNew: false))).tidyKind(places: []) == nil)
        #expect(plan(.planned(ruleID: UUID(), steps: [])).tidyKind(places: []) == nil)
        #expect(plan(.noMatch).tidyKind(places: []) == nil)
    }

    @Test func onlyOldInstallersAreOffered() {
        let now = Date.now
        #expect(makeInfo("App.dmg", ageInDays: 15, now: now).isOldInstaller(now: now))
        #expect(!makeInfo("App.dmg", ageInDays: 1, now: now).isOldInstaller(now: now))
        #expect(!makeInfo("App.zip", ageInDays: 15, now: now).isOldInstaller(now: now))
    }

    @Test func suggestsFoldersChosenForSimilarFiles() {
        var learned = LearnedChoices()
        let recipes = URL(filePath: "/home/Recipes"), travel = URL(filePath: "/home/Travel")
        learned.add(about: "chocolate cake recipe", folder: recipes)
        learned.add(about: "hotel booking", folder: travel)
        #expect(learned.folders(like: "carrot cake recipe", count: 3) == [recipes])
        #expect(learned.folders(like: "nothing alike", count: 3).isEmpty)
    }

    @Test func onlyClearFoldersAreFiledByName() {
        let root = URL(filePath: "/home/x")
        let school = FolderTree(paths: [["Fall 2026"], ["Fall 2026", "CS 201"], ["Fall 2026", "CS 201", "Lectures"]])
        #expect(FilingSystem.guess(root: root, tree: school).isClear)
        #expect(!FilingSystem.guess(root: root, tree: FolderTree(paths: [["Travel"], ["Taxes"]])).isClear)
    }
}
