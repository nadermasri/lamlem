import Foundation
import LamlemCore
import Observation

@MainActor
@Observable
final class ActivityModel {
    enum Notice {
        case someNotUndone, logUnavailable
    }

    private(set) var records: [ActionRecord] = []
    private(set) var problems: [UUID: UndoProblem] = [:]
    private(set) var isBusy = false
    /// Goes up whenever files may have moved.
    private(set) var revision = 0
    var notice: Notice?
    /// Folders the app may use, which can change at any time.
    @ObservationIgnored var allowed: () -> AllowedFolders = { .all }
    @ObservationIgnored var allow: (URL) async -> Void = { _ in }

    private var workspace: Workspace?

    /// Can be undone now, or once a later change to the same file is undone.
    var reversible: [ActionRecord] {
        records.filter {
            switch problems[$0.id] {
            case nil, .laterChangeFirst, .folderNotAllowed: true
            default: false
            }
        }
    }

    var latestUndoable: ActionRecord? { records.last { problems[$0.id] == nil } }

    func days(undoableOnly: Bool) -> [ActivityDay] {
        ActivityTimeline.days(from: undoableOnly ? reversible : records)
    }

    func filesByRule(since date: Date) -> [UUID: Int] {
        ActivityCounts.filesByRule(in: records, since: date)
    }

    func files(from folder: URL, since date: Date) -> Int {
        ActivityCounts.files(from: folder, in: records, since: date)
    }

    func use(_ workspace: Workspace) async {
        self.workspace = workspace
        await refresh()
    }

    /// Previews have to look again.
    func filesArrived() {
        revision += 1
    }

    /// Samples are not the user's own files, and the window says so.
    var isSample: Bool { workspace?.isSample ?? false }

    /// Newest first. Changes that never happened are left out.
    func latest(_ count: Int) -> [ActionRecord] {
        let happened = records.reversed().lazy.filter { record in
            if case .failed = record.status { false } else { true }
        }
        return Array(happened.prefix(count))
    }

    func undo(change id: UUID) async {
        await perform { try await $0.undo(change: id) }
    }

    func undo(run id: UUID) async {
        await perform { try await $0.undo(run: id) }
    }

    /// Newest first. Stops when something could not be undone, so the message about it stays.
    func undo(runs: [UUID]) async {
        for run in runs {
            await undo(run: run)
            if notice != nil { return }
        }
    }

    func undoLast() async {
        guard let id = latestUndoable?.id else { return }
        await undo(change: id)
    }

    private func perform(_ work: (Undoer) async throws -> UndoReport) async {
        guard let workspace, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            notice = try await work(workspace.undoer).hasFailures ? .someNotUndone : nil
        } catch {
            notice = .logUnavailable
        }
        await refresh()
    }

    func refresh() async {
        guard let workspace else { return }
        let latest = await workspace.log.records
        var reasons = await workspace.undoer.problems()
        let allowed = allowed()
        for record in latest where reasons[record.id] == nil {
            reasons[record.id] = record.folderMissingForUndo(allowed).map(UndoProblem.folderNotAllowed)
        }
        records = latest
        problems = reasons
        revision += 1
    }
}
