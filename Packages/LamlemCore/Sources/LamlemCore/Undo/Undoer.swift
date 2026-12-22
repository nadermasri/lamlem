import Foundation

/// Reverses logged changes. It never replaces a file, and undoing a copy sends the copy to the Trash.
public actor Undoer {
    private let log: ActionLog
    private let trash: any Trashing
    private let mover: FileMover

    public init(log: ActionLog, trash: any Trashing = SystemTrash()) {
        self.log = log
        self.trash = trash
        mover = FileMover(trash: trash)
    }

    /// Every change that cannot be undone right now, with the reason.
    public func problems() async -> [UUID: UndoProblem] {
        let records = await log.records
        let resolver = UndoResolver(records: records)
        return records.reduce(into: [:]) { $0[$1.id] = resolver.problem(with: $1) }
    }

    public func undo(change id: UUID) async throws -> UndoReport {
        try await undo(await log.records.filter { $0.id == id })
    }

    /// Newest first. Changes that failed or were already undone are left out of the report.
    public func undo(run id: UUID) async throws -> UndoReport {
        try await undo(await log.records.filter { record in
            guard record.runID == id else { return false }
            switch record.status {
            case .failed, .undone: return false
            case .started, .done, .undoing: return true
            }
        })
    }

    /// The dry run for undoing a whole run. Changes nothing.
    public func preview(run id: UUID) async -> UndoReport {
        let records = await log.records
        let resolver = UndoResolver(records: records)
        let items = records.reversed().filter { $0.runID == id }.compactMap { record -> UndoReport.Item? in
            switch resolver.problem(with: record) {
            case .neverHappened, .alreadyUndone: nil
            // The later change is undone first, so by then this is no longer in the way.
            case nil, .laterChangeFirst: .init(recordID: record.id, result: .wouldUndo)
            case .some(let problem): .init(recordID: record.id, result: .failed(problem))
            }
        }
        return UndoReport(items: items)
    }

    private func undo(_ records: [ActionRecord]) async throws -> UndoReport {
        var report = UndoReport(items: [])
        for record in records.reversed() {
            report.items.append(.init(recordID: record.id, result: try await undo(record)))
        }
        return report
    }

    private func undo(_ record: ActionRecord) async throws -> UndoReport.Result {
        let current: URL
        do throws(UndoProblem) {
            current = try UndoResolver(records: await log.records).locate(record)
        } catch {
            return .failed(error)
        }

        try await log.startUndo(record.id)
        let restored: URL?
        do {
            restored = try reverse(record, at: current)
        } catch {
            try await log.failUndo(record.id)
            return .failed(.failed(ActionFailure(error)))
        }
        try await log.finishUndo(record.id, .init(
            date: .now, url: restored, identity: restored.flatMap(FileIdentity.of)))
        return .undone
    }

    private func reverse(_ record: ActionRecord, at current: URL) throws -> URL? {
        switch record.operation {
        case .move, .rename, .moveToTrash:
            return try mover.move(current, to: record.source)
        case .copy:
            return try trash.trash(current)
        case .addTags:
            // Only takes off the tags that were added, so tags added by hand since then stay.
            let added = Set(record.newTags ?? []).subtracting(record.previousTags ?? [])
            try FinderTags.write(FinderTags.read(current).filter { !added.contains($0) }, to: current)
            return current
        }
    }
}
