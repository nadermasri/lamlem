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
    var notice: Notice?

    private var workspace: DemoWorkspace?

    /// Can be undone now, or once a later change to the same file is undone.
    var reversible: [ActionRecord] {
        records.filter { [nil, .laterChangeFirst].contains(problems[$0.id]) }
    }

    var latestUndoable: ActionRecord? { records.last { problems[$0.id] == nil } }

    func days(undoableOnly: Bool) -> [ActivityDay] {
        ActivityTimeline.days(from: undoableOnly ? reversible : records)
    }

    func load() async {
        do {
            if workspace == nil {
                guard !isBusy else { return }
                isBusy = true
                defer { isBusy = false }
                workspace = try await DemoWorkspace.make()
            }
            await refresh()
        } catch {
            notice = .logUnavailable
        }
    }

    func undo(change id: UUID) async {
        await perform { try await $0.undo(change: id) }
    }

    func undo(run id: UUID) async {
        await perform { try await $0.undo(run: id) }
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

    private func refresh() async {
        guard let workspace else { return }
        let latest = await workspace.log.records
        let reasons = await workspace.undoer.problems()
        records = latest
        problems = reasons
    }
}
