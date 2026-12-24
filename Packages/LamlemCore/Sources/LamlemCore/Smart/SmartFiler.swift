import Foundation

/// Finds a folder in steps: what the file is about, which topic folder fits, and then which folder in it.
/// Files that call for the same new folder share one.
actor SmartFiler {
    enum Place: Equatable {
        case folder(URL)
        case suggestion(URL, isNew: Bool)
        case none
    }

    struct Result: Equatable {
        var about: String?
        var place: Place
    }

    /// Longer lists make the model less exact.
    static let maxOptions = 40
    private static let maxExamples = 6

    private let chooser: any FolderChoosing
    private let learned: LearnedChoices
    private var suggested: [URL] = []
    /// One folder for all of these, or every shop would get its own.
    private static let moneyKinds: Set<String> = ["receipt", "invoice"]
    /// Translated by the app.
    private static var moneyFolder: String { Bundle.main.localizedString(forKey: "Invoices and receipts", value: nil, table: nil) }

    init(chooser: any FolderChoosing, learned: LearnedChoices) {
        self.chooser = chooser
        self.learned = learned
    }

    func place(_ glimpse: FileGlimpse, in folders: SmartFolders) async throws -> Result {
        guard let file = try await chooser.describe(glimpse) else { return Result(place: .none) }
        return Result(about: file.about, place: try await place(file, glimpse, in: folders))
    }

    private func place(_ file: FileDescription, _ glimpse: FileGlimpse, in folders: SmartFolders) async throws -> Place {
        let name = glimpse.url.lastPathComponent
        let topics = folders.topics
        let words = [name, file.about, file.topic].joined(separator: " ")
        let examples = learned.nearest(to: words, count: Self.maxExamples)
        var options = topics
        if topics.count > Self.maxOptions {
            // Too many to compare at once, so first the area, then what is in it.
            let areas = Self.areas(of: topics)
            let answer = try await ask(file, name, areas, examples, folders)
            guard case .option(let path) = answer.pick else { return suggestion(for: answer, kind: file.kind, in: folders) }
            options = topics.filter { $0.starts(with: path.components(separatedBy: "/")) }
            options = Self.shorten(options, near: words)
        }
        let answer = try await ask(file, name, options, examples, folders)
        guard case .option(let path) = answer.pick else { return suggestion(for: answer, kind: file.kind, in: folders) }
        let topic = path.components(separatedBy: "/")
        guard options.contains(topic) else { return .none }
        return place(file, glimpse, in: topic, isSure: answer.isSure, folders)
    }

    private func ask(
        _ file: FileDescription, _ name: String, _ options: [[String]], _ examples: [LearnedChoices.Choice],
        _ folders: SmartFolders
    ) async throws -> FolderAnswer {
        let shown = examples.compactMap { choice -> FolderQuestion.Example? in
            guard let path = folders.path(of: choice.folder),
                  let option = options.filter({ path.starts(with: $0) }).max(by: { $0.count < $1.count }) else { return nil }
            return .init(about: choice.about, path: option.joined(separator: "/"))
        }
        return try await chooser.choose(FolderQuestion(
            file: file, name: name, options: options.map { $0.joined(separator: "/") }, examples: shown))
    }

    /// Lectures, assignments and so on inside the chosen folder, recognized by name.
    private func place(
        _ file: FileDescription, _ glimpse: FileGlimpse, in topic: [String], isSure: Bool, _ folders: SmartFolders
    ) -> Place {
        guard let url = folders.url(topic) else { return .none }
        let types = folders.types(in: topic)
        if types.isEmpty { return isSure ? .folder(url) : .suggestion(url, isNew: false) }

        let named = FilingType.of(glimpse.url.lastPathComponent) ?? FilingType.of(String(glimpse.text.prefix(200)))
        guard let type = named ?? FilingType.of(file.about) ?? FilingType.of(file.kind) else {
            return .suggestion(url, isNew: false)
        }
        var own = types.filter { FilingType.of($0.last ?? "") == type }
        // A line or two of text is too little to tell a lecture from an assignment.
        var isSure = isSure && (named != nil || !(20..<200).contains(glimpse.text.count))
        // Slides and notes on a subject are hard to tell apart, but notes may also be something personal.
        if own.isEmpty, type == .notes {
            own = types.filter { FilingType.of($0.last ?? "") == .lectures }
            isSure = false
        }
        if let only = own.first, let folder = folders.url(only) {
            return isSure && own.count == 1 ? .folder(folder) : .suggestion(folder, isNew: false)
        }
        guard let usual = folders.usualName(for: type), let folder = folders.url(topic + [usual]) else {
            return .suggestion(url, isNew: false)
        }
        return .suggestion(folder, isNew: true)
    }

    /// A new folder goes beside the user's others, at the top of a chosen folder.
    private func suggestion(for answer: FolderAnswer, kind: String, in folders: SmartFolders) -> Place {
        guard case .new(let name) = answer.pick else { return .none }
        let parts = name.components(separatedBy: "/")
        let wanted = Self.moneyKinds.contains(kind) ? Self.moneyFolder : parts.last
        guard let last = wanted.map(FileNaming.sanitize), !last.isEmpty else { return .none }
        // "CS 201" is not a new folder when there is a "CS 201 Data Structures".
        let words = FilingText(last)
        if let existing = folders.topics.first(where: { FilingText($0.last ?? "").contains(words) }),
           let url = folders.url(existing) {
            return .suggestion(url, isNew: false)
        }
        if let same = suggested.first(where: { Self.isSame($0.lastPathComponent, last) }) { return .suggestion(same, isNew: true) }
        let root = folders.rootNames.first { $0 == parts.first && parts.count > 1 } ?? folders.rootNames.first
        guard let root, let url = folders.url([root, last.prefix(1).localizedUppercase + last.dropFirst()]) else { return .none }
        suggested.append(url)
        return .suggestion(url, isNew: true)
    }

    /// Ignores case and a plural s.
    private static func isSame(_ first: String, _ second: String) -> Bool {
        func plain(_ name: String) -> String { String(name.foldedForMatching.reversed().drop { $0 == "s" }) }
        return plain(first) == plain(second)
    }

    /// The upper folders, as deep as the limit allows.
    static func areas(of topics: [[String]]) -> [[String]] {
        func upTo(_ depth: Int) -> [[String]] {
            var seen: Set<[String]> = []
            return topics.map { Array($0.prefix(depth)) }.filter { seen.insert($0).inserted }
        }
        var depth = 1
        while depth < FolderTree.maxDepth + 1, upTo(depth + 1).count <= maxOptions { depth += 1 }
        return upTo(depth)
    }

    /// Folders that share a word with the file stay in.
    private static func shorten(_ options: [[String]], near text: String) -> [[String]] {
        guard options.count > maxOptions * 2 else { return options }
        let words = FilingText(text)
        let near = options.filter { words.contains(FilingText($0.last ?? "")) }
        return Array((near + options.filter { !near.contains($0) }).prefix(maxOptions * 2))
    }
}
