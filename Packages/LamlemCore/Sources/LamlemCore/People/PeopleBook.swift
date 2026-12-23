import Foundation

/// A face as numbers. Prints of the same person are close to each other.
public struct FacePrint: Codable, Sendable, Equatable {
    let values: [Float]

    /// Nil when there is nothing to compare.
    public init?(_ values: [Float]) {
        let length = values.reduce(0) { $0 + $1 * $1 }.squareRoot()
        guard length.isFinite, length > 0 else { return nil }
        self.values = values.map { $0 / length }
    }

    /// 1 for the same picture, around 0 for unrelated ones.
    public func similarity(to other: FacePrint) -> Float {
        guard values.count == other.values.count else { return 0 }
        return zip(values, other.values).reduce(0) { $0 + $1.0 * $1.1 }
    }

    public init(from decoder: any Decoder) throws {
        let data = try decoder.singleValueContainer().decode(Data.self)
        let bits = stride(from: 0, to: data.count - data.count % 4, by: 4).map { start in
            (0..<4).reduce(UInt32(0)) { $0 | UInt32(data[data.startIndex + start + $1]) << (8 * UInt32($1)) }
        }
        guard let print = FacePrint(bits.map(Float.init(bitPattern:))) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Empty face print"))
        }
        self = print
    }

    public func encode(to encoder: any Encoder) throws {
        var data = Data()
        for value in values { withUnsafeBytes(of: value.bitPattern.littleEndian) { data.append(contentsOf: $0) } }
        var container = encoder.singleValueContainer()
        try container.encode(data)
    }
}

public struct Person: Codable, Sendable, Equatable, Identifiable {
    static let limit = 30

    public let id: UUID
    public let name: String
    public private(set) var examples: [FacePrint]

    /// The first examples were picked by the user, so later ones make room before they do.
    mutating func add(_ prints: [FacePrint]) {
        for print in prints where !examples.contains(where: { $0.similarity(to: print) > 0.99 }) {
            if examples.count >= Self.limit { examples.remove(at: Self.limit / 2) }
            examples.append(print)
        }
    }

    init(id: UUID = UUID(), name: String, examples: [FacePrint] = []) {
        self.id = id
        self.name = name
        self.examples = []
        add(examples)
    }
}

/// The people the user named, with examples of their faces.
public struct PeopleBook: Codable, Sendable, Equatable {
    public private(set) var people: [Person] = []

    public init() {}

    /// The name as it can be used for a folder. Nil when nothing is left of it.
    public static func folderName(_ name: String) -> String? {
        let name = name.replacing("/", with: "-").replacing(":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
        let visible = String(name.drop { $0 == "." || $0 == " " })
        return visible.isEmpty || visible.utf8.count > 200 ? nil : visible
    }

    public func person(named name: String) -> Person? {
        people.first { $0.name.foldedForMatching == name.foldedForMatching }
    }

    /// Adds to the person with this name, or starts a new one.
    public mutating func add(_ prints: [FacePrint], toPersonNamed name: String) {
        guard !prints.isEmpty, let name = Self.folderName(name) else { return }
        if let index = people.firstIndex(where: { $0.name.foldedForMatching == name.foldedForMatching }) {
            people[index].add(prints)
        } else {
            people.append(Person(name: name, examples: prints))
        }
    }

    public mutating func remove(_ id: Person.ID) {
        people.removeAll { $0.id == id }
    }
}

public struct PeopleStore: Sendable {
    private let file: PrivateJSONFile<PeopleBook>

    public init(url: URL) {
        file = PrivateJSONFile(url: url)
    }

    public func load() throws -> PeopleBook? { try file.load() }
    public func save(_ book: PeopleBook) throws { try file.save(book) }

    /// Copies that were set aside because they were damaged hold faces too.
    public func deleteAll() throws {
        let folder = file.url.deletingLastPathComponent()
        let name = file.url.deletingPathExtension().lastPathComponent
        for url in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        where url.lastPathComponent == name + ".json"
            || url.lastPathComponent.hasPrefix(name + ".damaged-") && url.pathExtension == "json" {
            try FileManager.default.removeItem(at: url)
        }
    }
}
