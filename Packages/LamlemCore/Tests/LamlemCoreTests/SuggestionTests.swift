import Foundation
import Testing
@testable import LamlemCore

@Suite struct SuggestionTests {
    private let folder = URL(filePath: "/nonexistent/Downloads", directoryHint: .isDirectory)

    private func find(_ files: [FileInfo]) async -> [Suggestion] {
        await PatternSuggester().suggestions(for: files, in: folder, now: .now)
    }

    private func patterns(_ names: [String]) async -> [Suggestion.Pattern] {
        await find(names.map { makeInfo($0) }).map(\.pattern)
    }

    @Test func screenshotsNeedToPileUp() async {
        let files = (1...5).map { makeInfo("Screenshot \($0).png", screenshot: true) }
        #expect(await find(Array(files.dropLast())).isEmpty)
        #expect(await find(files) == [Suggestion(pattern: .screenshots, count: 5, parent: "Pictures")])
    }

    @Test func onlyOldInstallersCount() async {
        let old = ["Editor.dmg", "Player.pkg", "Viewer.dmg"].map { makeInfo($0, ageInDays: 20) }
        #expect(await find(old) == [Suggestion(pattern: .oldInstallers, count: 3)])
        #expect(await find(old.dropLast() + [makeInfo("New.dmg", ageInDays: 2)]).isEmpty)
    }

    @Test func sharedWordsAreFound() async {
        #expect(await patterns(["Lecture 1.pdf", "lecture_2.pdf", "CS Lecture.pdf", "Lectures 4.pdf"]) == [.name("Lecture")])
        #expect(await patterns(["Lecture 1.pdf", "Lecture 2.pdf", "Lecture-3.pdf", "Lecture4 Lecture.pdf"]) == [.name("Lecture")])
        #expect(await patterns(["Résumé 1.pdf", "resume 2.pdf", "Résumé 3.pdf", "Résumé.pdf"]) == [.name("Résumé")])
        #expect(await patterns(["فاتورة 1.pdf", "فاتورة 2.pdf", "فاتورة 3.pdf", "فاتورة 4.pdf"]) == [.name("فاتورة")])
    }

    @Test func wordsThatSayNothingAreIgnored() async {
        #expect(await patterns((1...6).map { "Untitled document copy \($0).txt" }).isEmpty)
        #expect(await patterns((1...6).map { "December \($0).txt" }).isEmpty)
        #expect(await patterns((1...6).map { "IMG_\($0).jpg" }).isEmpty)
        #expect(await patterns(["Port 1.txt", "Port 2.txt", "Port 3.txt", "Port 4.txt", "Report.txt"]).isEmpty)
    }

    @Test func photosGoToPictures() async {
        let found = await find((1...4).map { makeInfo("Wedding \($0).jpg") })
        let base = URL(filePath: "/nonexistent", directoryHint: .isDirectory)
        #expect(found.first?.rule(in: base, name: "Wedding").actions
            == [.move(to: base.appending(path: "Pictures/Wedding", directoryHint: .isDirectory))])
    }

    @Test func websitesUseThePageAndSkipMail() async {
        func from(_ sources: [String]) -> [FileInfo] { (1...5).map { makeInfo("\($0).pdf", sources: sources) } }
        #expect(await find(from(["https://cdn.example.net/a", "https://www.school.example/x"])).map(\.pattern)
            == [.website("school.example")])
        #expect(await find(from(["https://a.googleusercontent.com/a", "https://mail.google.com/"])).isEmpty)
        #expect(await find(from(["http://192.168.1.1/a"])).isEmpty)
        #expect(await find(from([])).isEmpty)
    }

    @Test func rulesPickTheCountedFiles() async throws {
        let now = Date.now
        let files = (1...5).map { makeInfo("Report \($0).pdf", sources: ["https://school.example/\($0)"]) }
            + (1...3).map { makeInfo("App \($0).dmg", ageInDays: 20) }
            + (1...5).map { makeInfo("Shot \($0).png", screenshot: true) }
        let found = await find(files)
        #expect(found.count == 4)
        for suggestion in found {
            let rule = suggestion.rule(in: folder, name: "Test")
            var count = 0
            for file in files {
                let evaluator = ConditionEvaluator(file: file, content: FileContent(file: file, classifier: nil), now: now)
                if try await evaluator.matches(rule) { count += 1 }
            }
            #expect(count == suggestion.count)
        }
    }

    @Test func filesWithARuleAreLeftOut() async throws {
        let setup = try Setup()
        for number in 1...4 { _ = try setup.add("Lecture \(number).txt") }
        let before = setup.temp.snapshot()
        func find(_ rules: [Rule], in folder: URL? = nil) async throws -> [Suggestion.Pattern] {
            try await PatternSuggester()
                .suggestions(for: folder ?? setup.inbox, rules: rules, base: setup.temp.url).map(\.pattern)
        }
        #expect(try await find([]) == [.name("Lecture")])
        var rule = setup.rule([.moveToTrash])
        rule.isEnabled = false
        #expect(try await find([rule]).isEmpty)
        let reader = Rule(name: "Lectures", conditions: [.documentType(.lectureSlides)], actions: [.moveToTrash])
        #expect(try await find([reader]).isEmpty)
        #expect(setup.temp.snapshot() == before)
    }

    @Test func aFolderThatCollectsThemGetsNoSuggestion() async throws {
        let temp = try TempFolder()
        let lectures = try temp.folder("My Lectures")
        for number in 1...4 { try temp.file("My Lectures/Lecture \(number).txt") }
        #expect(try await PatternSuggester().suggestions(for: lectures, rules: [], base: temp.url).isEmpty)
    }

    @Test func tenThousandFilesAreQuick() async throws {
        let temp = try TempFolder()
        for number in 0..<10_000 { try temp.file("Budget word\(number % 90) \(number).txt", bytes: 1) }
        let rules = [Rule(name: "Images", conditions: [.kind(.image)], actions: [.moveToTrash])]
        var found: [Suggestion] = []
        let time = try await ContinuousClock().measure {
            found = try await PatternSuggester().suggestions(for: temp.url, rules: rules, base: temp.url)
        }
        print("Suggestions for 10,000 files took \(time)")
        #expect(found.first?.count == 10_000)
        #expect(time < .seconds(10))
    }

    @Test func summaryIsDueOnMondayMorning() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        func date(_ day: Int, _ hour: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
        }
        // 21 December 2026 is a Monday.
        #expect(!WeeklySummary.isDue(last: date(15, 12), now: date(21, 8), calendar: calendar))
        #expect(WeeklySummary.isDue(last: date(15, 12), now: date(21, 9), calendar: calendar))
        #expect(WeeklySummary.isDue(last: date(15, 12), now: date(24, 20), calendar: calendar))
        #expect(!WeeklySummary.isDue(last: date(21, 9), now: date(24, 20), calendar: calendar))
    }
}
