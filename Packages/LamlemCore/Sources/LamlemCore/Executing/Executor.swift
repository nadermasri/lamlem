import Foundation

/// Carries out plans. Each change is logged before it happens; if it cannot be logged, it is not made.
public actor Executor {
    public enum Mode: Sendable {
        case dryRun, live
    }

    private struct Run {
        let id: UUID
        let ruleID: UUID
        let ruleName: String
    }

    private let log: ActionLog
    private let trash: any Trashing
    private let mover: FileMover
    private let now: @Sendable () -> Date

    public init(
        log: ActionLog,
        trash: any Trashing = SystemTrash(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.log = log
        self.now = now
        self.trash = trash
        mover = FileMover(trash: trash)
    }

    /// Throws only if the log cannot be written. Problems with single files are in the report.
    public func run(_ plans: [FilePlan], rules: [Rule], mode: Mode) async throws -> RunReport {
        let names = Dictionary(rules.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        var report = RunReport(runID: UUID(), items: [])

        for plan in plans {
            guard case .planned(let ruleID, let steps) = plan.outcome, !steps.isEmpty else { continue }
            if let failure = problem(with: plan) {
                report.items.append(.init(file: plan.file, finalURL: plan.file, result: .failed(failure)))
                continue
            }
            switch mode {
            case .dryRun:
                report.items.append(.init(file: plan.file, finalURL: plan.file, result: .wouldDo(steps)))
            case .live:
                let run = Run(id: report.runID, ruleID: ruleID, ruleName: names[ruleID] ?? "")
                report.items.append(try await perform(steps, on: plan.file, run: run))
            }
        }
        return report
    }

    private func problem(with plan: FilePlan) -> ActionFailure? {
        guard let current = FileIdentity.of(plan.file) else { return .fileMissing }
        return current == plan.identity ? nil : .fileChanged
    }

    /// Follows the file's real location, which can differ from the plan. Stops at the first failure.
    private func perform(_ steps: [PlannedStep], on file: URL, run: Run) async throws -> RunReport.Item {
        var current: URL? = file
        for step in steps {
            guard let source = current else { break }
            let record: ActionRecord
            do {
                guard let made = try makeRecord(for: step, source: source, run: run) else { continue }
                record = made
            } catch {
                return .init(file: file, finalURL: source, result: .failed(ActionFailure(error)))
            }

            try await log.start(record)
            let destination: URL?
            do {
                destination = try apply(record)
            } catch {
                let failure = ActionFailure(error)
                try await log.fail(record.id, failure)
                return .init(file: file, finalURL: source, result: .failed(failure))
            }
            try await log.finish(
                record.id, destination: destination, identity: destination.flatMap(FileIdentity.of))
            if record.operation != .copy { current = destination }
        }
        return .init(file: file, finalURL: current, result: .done)
    }

    /// Returns nil when there is nothing to change.
    private func makeRecord(for step: PlannedStep, source: URL, run: Run) throws -> ActionRecord? {
        var record = ActionRecord(
            id: UUID(), runID: run.id, date: now(), ruleID: run.ruleID, ruleName: run.ruleName,
            operation: .move, source: source, destination: nil,
            identity: FileIdentity.of(source), previousTags: nil, newTags: nil, status: .started)

        switch step {
        case .move(_, let target):
            record.operation = .move
            record.destination = renamedIfNeeded(target, plannedFrom: step, source: source)
        case .copy(_, let target):
            record.operation = .copy
            record.destination = renamedIfNeeded(target, plannedFrom: step, source: source)
        case .rename(_, let target):
            record.operation = .rename
            record.destination = source.deletingLastPathComponent()
                .appending(path: target.lastPathComponent, directoryHint: .notDirectory)
        case .addTags(let tags, _):
            let existing = try FinderTags.read(source)
            let added = tags.filter { !existing.contains($0) }
            guard !added.isEmpty else { return nil }
            record.operation = .addTags
            record.destination = source
            record.previousTags = existing
            record.newTags = existing + added
        case .moveToTrash:
            record.operation = .moveToTrash
        }
        return record
    }

    /// If an earlier rename had to pick another name, keep that name in the next folder too.
    private func renamedIfNeeded(_ target: URL, plannedFrom step: PlannedStep, source: URL) -> URL {
        let planned: URL
        switch step {
        case .move(let from, _), .copy(let from, _): planned = from
        default: return target
        }
        guard planned.lastPathComponent != source.lastPathComponent else { return target }
        return target.deletingLastPathComponent()
            .appending(path: source.lastPathComponent, directoryHint: .notDirectory)
    }

    private func apply(_ record: ActionRecord) throws -> URL? {
        switch record.operation {
        case .move, .rename:
            guard let target = record.destination else { return nil }
            return try mover.move(record.source, to: target)
        case .copy:
            guard let target = record.destination else { return nil }
            return try mover.copy(record.source, to: target)
        case .addTags:
            try FinderTags.write(record.newTags ?? [], to: record.source)
            return record.source
        case .moveToTrash:
            return try trash.trash(record.source)
        }
    }
}
