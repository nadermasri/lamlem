/// Why a change cannot be undone right now.
public enum UndoProblem: Error, Sendable, Equatable {
    case fileMissing
    /// Another file has taken its place, or a copy was edited.
    case fileChanged
    case laterChangeFirst
    case locationUnknown
    case interrupted
    case neverHappened
    case alreadyUndone
    case failed(ActionFailure)
}
