import Foundation

public struct UndoReport: Sendable, Equatable {
    public enum Result: Sendable, Equatable {
        case undone
        case wouldUndo
        case failed(UndoProblem)
    }

    public struct Item: Sendable, Equatable {
        public var recordID: UUID
        public var result: Result
    }

    public var items: [Item]

    public var hasFailures: Bool {
        items.contains { if case .failed = $0.result { true } else { false } }
    }
}
