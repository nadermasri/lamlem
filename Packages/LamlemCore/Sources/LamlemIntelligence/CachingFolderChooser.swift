import LamlemCore

/// Remembers answers, so opening the gallery again does not look into every file again.
public actor CachingFolderChooser: FolderChoosing {
    private static let limit = 2_000

    private let base: any FolderChoosing
    private var descriptions: [FileGlimpse: FileDescription] = [:]
    private var answers: [FolderQuestion: FolderAnswer] = [:]

    public init(_ base: any FolderChoosing) {
        self.base = base
    }

    public func describe(_ file: FileGlimpse) async throws -> FileDescription? {
        if let description = descriptions[file] { return description }
        try Task.checkCancellation()
        guard let description = try await base.describe(file) else { return nil }
        if descriptions.count >= Self.limit { descriptions.removeAll() }
        descriptions[file] = description
        return description
    }

    public func choose(_ question: FolderQuestion) async throws -> FolderAnswer {
        if let answer = answers[question] { return answer }
        try Task.checkCancellation()
        let answer = try await base.choose(question)
        if answers.count >= Self.limit { answers.removeAll() }
        answers[question] = answer
        return answer
    }
}
