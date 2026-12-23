import Foundation

public protocol FaceReading: Sendable {
    /// The faces that matter in a picture. People small in the background are left out.
    func faces(in picture: URL, changed: Date) async throws -> [FacePrint]
}

/// Says who may be in a picture. It never decides, since a wrong name is easy to miss.
public struct PeopleFinder: Sendable {
    enum Found: Sendable, Equatable {
        case nobody
        case unknown
        case person(Person)
        case several([Person])
    }

    /// In a small trial, different people scored up to 0.41 and the same person from 0.47.
    static let threshold: Float = 0.45
    /// Two people who both fit are too alike to name one.
    static let margin: Float = 0.05

    private let book: PeopleBook
    private let reader: any FaceReading

    public init(book: PeopleBook, reader: any FaceReading) {
        self.book = book
        self.reader = reader
    }

    func find(in file: FileInfo) async throws -> Found {
        let faces = try await reader.faces(in: file.url, changed: file.modified)
        if faces.isEmpty { return .nobody }
        var people: [Person] = []
        for person in faces.compactMap({ Self.person(for: $0, in: book) }) where !people.contains(where: { $0.id == person.id }) {
            people.append(person)
        }
        guard let first = people.first else { return .unknown }
        return people.count == 1 ? .person(first) : .several(people)
    }

    static func person(for face: FacePrint, in book: PeopleBook) -> Person? {
        let ranked = book.people.map { (person: $0, score: score(face, $0)) }.sorted { $0.score > $1.score }
        guard let best = ranked.first, best.score >= threshold else { return nil }
        if ranked.count > 1, best.score - ranked[1].score < margin { return nil }
        return best.person
    }

    /// The two closest examples, so one odd photo does not decide.
    private static func score(_ face: FacePrint, _ person: Person) -> Float {
        let closest = person.examples.map { $0.similarity(to: face) }.sorted(by: >).prefix(2)
        return closest.isEmpty ? 0 : closest.reduce(0, +) / Float(closest.count)
    }
}
