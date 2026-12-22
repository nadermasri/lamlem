import Foundation

/// One change to one file, with what is needed to reverse it.
public struct ActionRecord: Identifiable, Codable, Sendable, Equatable {
    public enum Operation: String, Codable, Sendable {
        case move, copy, rename, addTags, moveToTrash
    }

    public enum Status: Codable, Sendable, Equatable {
        /// Written before acting. If it stays, the app stopped midway and the result is unknown.
        case started
        case done
        case failed(ActionFailure)
        /// Written before undoing. If it stays, the app stopped midway and the result is unknown.
        case undoing
        case undone(Restoration)
    }

    /// Where the file ended up when the action was undone.
    public struct Restoration: Codable, Sendable, Equatable {
        public var date: Date
        public var url: URL?
        public var identity: FileIdentity?
    }

    public var id: UUID
    public var runID: UUID
    public var date: Date
    public var ruleID: UUID
    public var ruleName: String
    public var operation: Operation
    public var source: URL
    /// Planned at first, then where the file really ended up.
    public var destination: URL?
    /// The file before the action, then the resulting file once done.
    public var identity: FileIdentity?
    public var previousTags: [String]?
    public var newTags: [String]?
    public var status: Status
}

public enum ActionFailure: Error, Codable, Sendable, Equatable {
    case fileMissing
    case fileChanged
    case notPermitted
    case diskFull
    case other(String)

    init(_ error: any Error) {
        if let failure = error as? ActionFailure {
            self = failure
            return
        }
        let error = error as NSError
        let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError
        let posix = [error, underlying].compactMap { $0 }.first { $0.domain == NSPOSIXErrorDomain }?.code
        switch (error.domain, error.code, posix.map(Int32.init)) {
        case (_, _, ENOENT), (NSCocoaErrorDomain, NSFileNoSuchFileError, _),
             (NSCocoaErrorDomain, NSFileReadNoSuchFileError, _):
            self = .fileMissing
        case (_, _, EACCES), (_, _, EPERM), (_, _, EROFS),
             (NSCocoaErrorDomain, NSFileWriteNoPermissionError, _),
             (NSCocoaErrorDomain, NSFileReadNoPermissionError, _):
            self = .notPermitted
        case (_, _, ENOSPC), (NSCocoaErrorDomain, NSFileWriteOutOfSpaceError, _):
            self = .diskFull
        default:
            self = .other(error.localizedDescription)
        }
    }
}
