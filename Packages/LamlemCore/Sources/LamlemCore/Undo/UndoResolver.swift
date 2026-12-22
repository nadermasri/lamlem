import Foundation

/// Finds where a changed file is now and whether its change can be reversed. It only reads.
struct UndoResolver {
    private let records: [ActionRecord]
    private let positions: [UUID: Int]
    private let positionsBySource: [String: [Int]]

    init(records: [ActionRecord]) {
        self.records = records
        positions = Dictionary(records.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { _, last in last })
        positionsBySource = Dictionary(grouping: records.indices) { records[$0].source.path }
    }

    func problem(with record: ActionRecord) -> UndoProblem? {
        do throws(UndoProblem) {
            _ = try locate(record)
            return nil
        } catch {
            return error
        }
    }

    func locate(_ record: ActionRecord) throws(UndoProblem) -> URL {
        switch record.status {
        case .done: break
        case .started, .undoing: throw .interrupted
        case .failed: throw .neverHappened
        case .undone: throw .alreadyUndone
        }

        var url = record.destination
        var identity = record.identity
        if let next = nextChange(after: record) {
            switch next.status {
            case .done: throw .laterChangeFirst
            case .started, .undoing: throw .interrupted
            case .failed: break
            case .undone(let restoration): (url, identity) = (restoration.url, restoration.identity)
            }
        }

        guard let url, let identity else { throw .locationUnknown }
        guard let current = FileIdentity.of(url) else { throw .fileMissing }
        // Undoing a copy puts it in the Trash, so it must be exactly the copy that was made.
        let matches = record.operation == .copy ? current == identity : current.isSameFile(as: identity)
        guard matches else { throw .fileChanged }
        return url
    }

    /// The next thing that happened to the same file. Copies leave the file where it was.
    private func nextChange(after record: ActionRecord) -> ActionRecord? {
        guard let position = positions[record.id], let path = record.destination?.path else { return nil }
        return positionsBySource[path]?.lazy
            .filter { $0 > position }
            .map { records[$0] }
            .first { $0.operation != .copy && isSameFile($0, record) }
    }

    private func isSameFile(_ next: ActionRecord, _ record: ActionRecord) -> Bool {
        if next.runID == record.runID { return true }
        guard let a = next.identity, let b = record.identity else { return false }
        return a.isSameFile(as: b)
    }
}
