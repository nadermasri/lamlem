import Foundation

public enum PlannedStep: Sendable, Equatable {
    case move(from: URL, to: URL)
    case copy(from: URL, to: URL)
    case rename(from: URL, to: URL)
    case addTags([String], to: URL)
    case moveToTrash(URL)
}

/// Why a file matched, or might match, a rule but is being left alone.
public enum HoldReason: Sendable, Equatable {
    /// The rule moves files into a folder the user has not allowed.
    case folderNotAllowed(URL)
    case intelligenceUnavailable
    case unreadableDocument
    case missingValue(token: String)
    case invalidRule
    /// The file belongs to this course, but not clearly to one of its folders.
    case needsFolder(subject: String)
    /// None of the user's own folders fits.
    case noPlace
    /// A folder that may fit. A new one is only made once the user agrees.
    case suggestsFolder(URL, isNew: Bool)
    case notUnderstood
    case suggestsPerson(String, folder: URL)
    case severalPeople([String])
    /// There is a face, but not of anyone the user named.
    case unknownPerson
    /// Looking inside takes too long for this preview.
    case notChecked
}

public struct FilePlan: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        case noMatch
        case planned(ruleID: UUID, steps: [PlannedStep])
        case held(ruleID: UUID, reason: HoldReason)
    }

    public var file: URL
    /// The file as it was when planned, so a later change is noticed before acting.
    public var identity: FileIdentity?
    public var outcome: Outcome
    /// What the file is about, if the model looked at it.
    public var about: String?
}
