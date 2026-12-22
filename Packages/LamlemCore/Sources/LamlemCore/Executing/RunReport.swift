import Foundation

public struct RunReport: Sendable, Equatable {
    public enum Result: Sendable, Equatable {
        case wouldDo([PlannedStep])
        case done
        case failed(ActionFailure)
    }

    public struct Item: Sendable, Equatable {
        public var file: URL
        /// Where the file is after the run. Nil when the Trash did not say.
        public var finalURL: URL?
        public var result: Result
    }

    public var runID: UUID
    public var items: [Item]
}
