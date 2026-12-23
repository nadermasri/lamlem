import Foundation

/// Where the user put files themselves, so similar ones can follow.
public struct LearnedChoices: Codable, Sendable, Equatable {
    public struct Choice: Codable, Sendable, Equatable {
        public var about: String
        public var folder: URL
    }

    private static let limit = 300

    public private(set) var choices: [Choice] = []

    public init() {}

    /// The latest choice for the same thing replaces an earlier one.
    public mutating func add(about: String, folder: URL) {
        let about = String(about.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        guard !about.isEmpty else { return }
        choices.removeAll { $0.about.foldedForMatching == about.foldedForMatching }
        choices.append(Choice(about: about, folder: folder))
        choices = choices.suffix(Self.limit)
    }

    /// Folders the user chose for files that share a word with this one.
    public func folders(like text: String, count: Int) -> [URL] {
        let words = Self.words(text)
        var seen: Set<URL> = []
        return nearest(to: text, count: choices.count)
            .filter { !Self.words($0.about).isDisjoint(with: words) }
            .map(\.folder).filter { seen.insert($0).inserted }.prefix(count).map(\.self)
    }

    /// The choices most like a file, then the latest ones.
    func nearest(to text: String, count: Int) -> [Choice] {
        let words = Self.words(text)
        return choices.enumerated()
            .map { (choice: $0.element, overlap: Self.words($0.element.about).intersection(words).count, order: $0.offset) }
            .sorted { ($0.overlap, $0.order) > ($1.overlap, $1.order) }
            .prefix(count).map(\.choice)
    }

    private static func words(_ text: String) -> Set<String> {
        Set(text.foldedForMatching.split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { $0.count > 3 })
    }
}

public struct LearnedChoicesStore: Sendable {
    private let file: PrivateJSONFile<LearnedChoices>

    public init(url: URL) {
        file = PrivateJSONFile(url: url)
    }

    public func load() throws -> LearnedChoices? { try file.load() }
    public func save(_ choices: LearnedChoices) throws { try file.save(choices) }
}
