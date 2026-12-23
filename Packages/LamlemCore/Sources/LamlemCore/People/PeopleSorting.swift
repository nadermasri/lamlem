import Foundation

/// A folder with one folder inside it for each person.
public struct PeopleSorting: Codable, Sendable, Equatable {
    public var root: URL

    public init(root: URL) {
        self.root = root
    }

    public func folder(for person: Person) -> URL {
        root.appending(path: person.name, directoryHint: .isDirectory)
    }
}

extension Rule {
    public var peopleSorting: PeopleSorting? {
        for case .sortByPerson(let sorting) in actions { return sorting }
        return nil
    }

    /// Takes a while for each file, so previews do not run it.
    public var looksInside: Bool { isSmart || peopleSorting != nil }
}

extension StepBuilder {
    /// Always a reason to ask, never a folder, so no photo moves by a guess.
    func question(aboutPeople sorting: PeopleSorting) async -> HoldReason {
        guard let people, file.kind == .image else { return .noPlace }
        if isPreview { return .notChecked }
        guard allowed.contains(sorting.root) else { return .folderNotAllowed(sorting.root) }
        // A picture that cannot be read is left to the other rules.
        guard let found = try? await people.find(in: file) else { return .noPlace }
        switch found {
        case .nobody: return .noPlace
        case .unknown: return .unknownPerson
        case .person(let person): return .suggestsPerson(person.name, folder: sorting.folder(for: person))
        case .several(let people): return .severalPeople(people.map(\.name))
        }
    }
}
