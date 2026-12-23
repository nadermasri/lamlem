import Foundation
import Testing
@testable import LamlemCore

/// Knows the faces by file name.
private struct FakeReader: FaceReading {
    let faces: [String: [FacePrint]]

    func faces(in picture: URL, changed: Date) throws -> [FacePrint] {
        guard let found = faces[picture.lastPathComponent] else { throw CocoaError(.fileReadCorruptFile) }
        return found
    }
}

@Suite struct PeopleTests {
    private static let sara = FacePrint([1, 0, 0])!
    private static let omar = FacePrint([0, 1, 0])!
    private static let stranger = FacePrint([0, 0, 1])!

    private func book() -> PeopleBook {
        var book = PeopleBook()
        book.add([Self.sara], toPersonNamed: "Sara")
        book.add([Self.omar], toPersonNamed: "Omar")
        return book
    }

    private func outcome(_ setup: Setup, _ faces: [FacePrint]?, allowed: AllowedFolders = .all,
                         isPreview: Bool = false) async throws -> FilePlan.Outcome? {
        let file = try setup.add("a.jpg")
        let root = try setup.temp.folder("People")
        let photos = try setup.temp.folder("Photos")
        let rules = [Rule(name: "People", conditions: [.kind(.image)], actions: [.sortByPerson(PeopleSorting(root: root))]),
                     Rule(name: "Photos", conditions: [.kind(.image)], actions: [.move(to: photos)])]
        let reader = FakeReader(faces: faces.map { ["a.jpg": $0] } ?? [:])
        let planner = Planner(allowed: allowed, people: PeopleFinder(book: book(), reader: reader), isPreview: isPreview)
        return try await planner.plan(files: [file], rules: rules).first?.outcome
    }

    @Test func aKnownPersonIsOnlySuggested() async throws {
        let setup = try Setup()
        let folder = try setup.temp.folder("People").appending(path: "Sara", directoryHint: .isDirectory)
        #expect(try await outcome(setup, [Self.sara])?.reason == .suggestsPerson("Sara", folder: folder))
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test func aStrangerBesideThemDoesNotMatter() async throws {
        guard case .suggestsPerson("Sara", _)? = try await outcome(try Setup(), [Self.stranger, Self.sara])?.reason
        else { return #expect(Bool(false)) }
    }

    @Test func severalNamedPeopleAreLeftToTheUser() async throws {
        #expect(try await outcome(try Setup(), [Self.sara, Self.omar, Self.sara])?.reason == .severalPeople(["Sara", "Omar"]))
    }

    @Test func aPhotoOfAStrangerStays() async throws {
        #expect(try await outcome(try Setup(), [Self.stranger])?.reason == .unknownPerson)
    }

    @Test(arguments: [[], nil] as [[FacePrint]?])
    func picturesWithoutAFaceGoToTheNextRule(faces: [FacePrint]?) async throws {
        guard case .planned? = try await outcome(try Setup(), faces) else { return #expect(Bool(false)) }
    }

    @Test func previewsDoNotLookAtFaces() async throws {
        #expect(try await outcome(try Setup(), [Self.sara], isPreview: true)?.reason == .notChecked)
    }

    @Test func aFolderThatIsNotAllowedIsNotSuggested() async throws {
        let setup = try Setup()
        let root = try setup.temp.folder("People")
        #expect(try await outcome(setup, [Self.sara], allowed: AllowedFolders([]))?.reason == .folderNotAllowed(root))
    }

    @Test func peopleWhoLookAlikeAreNotNamed() {
        var book = PeopleBook()
        book.add([FacePrint([1, 0.1, 0])!], toPersonNamed: "Sara")
        book.add([FacePrint([1, -0.1, 0])!], toPersonNamed: "Lara")
        #expect(PeopleFinder.person(for: FacePrint([1, 0, 0])!, in: book) == nil)
    }

    @Test func aWeakMatchIsNotNamed() {
        #expect(PeopleFinder.person(for: FacePrint([0.4, 0, 0.9])!, in: book()) == nil)
    }

    @Test func aNameIsMadeSafeForAFolder() {
        #expect(PeopleBook.folderName(" ../Sara: A ") == "-Sara- A")
        #expect(PeopleBook.folderName("..") == nil)
        #expect(PeopleBook.folderName("سارة") == "سارة")
    }

    @Test func theSameNameIsTheSamePerson() {
        var book = book()
        book.add([Self.stranger], toPersonNamed: "sara")
        #expect(book.people.map(\.name) == ["Sara", "Omar"])
        #expect(book.person(named: "SARA")?.examples.count == 2)
        for n in 0..<50 { book.add([FacePrint((0..<60).map { $0 == n ? 1 : 0 })!], toPersonNamed: "Sara") }
        #expect(book.person(named: "Sara")?.examples.count == Person.limit)
        #expect(book.person(named: "Sara")?.examples.first == Self.sara)
    }

    @Test func faceDataIsSavedAndFullyDeleted() throws {
        let setup = try Setup()
        let folder = try setup.temp.folder("support")
        let url = folder.appending(path: "people.json")
        let store = PeopleStore(url: url)
        let book = book()
        try store.save(book)
        #expect(try store.load() == book)
        try Data("broken".utf8).write(to: url)
        #expect(throws: (any Error).self) { try store.load() }
        try store.save(book)
        try Data().write(to: folder.appending(path: "rules.json"))
        try store.deleteAll()
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["rules.json"])
        #expect(try store.load() == nil)
    }

    @Test func smartSortingGoesAfterPeople() {
        let root = URL(filePath: "/tmp/x")
        let photos = Rule(name: "Photos", conditions: [.kind(.image)], actions: [.move(to: root)])
        let people = Rule(name: "People", conditions: [.kind(.image)], actions: [.sortByPerson(PeopleSorting(root: root))])
        let smart = Rule(name: "Smart", conditions: [.kind(.image)], actions: [.sortByContent(SmartSorting(roots: [root]))])
        #expect(Rule.adding(smart: smart, to: Rule.adding(smart: people, to: [photos])).map(\.name) == ["People", "Smart", "Photos"])
        #expect(Rule.adding(smart: people, to: Rule.adding(smart: smart, to: [photos])).map(\.name) == ["People", "Smart", "Photos"])
    }
}
