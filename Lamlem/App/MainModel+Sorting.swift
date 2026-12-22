import Foundation
import LamlemCore

extension MainModel {
    /// Sorts files that just arrived. Files Lamlem put there itself are left alone.
    func sortNew(_ files: [URL], in folderID: String) async {
        activity.filesArrived()
        guard let workspace else { return }
        while let folder = readyFolder(folderID), folder.rules.contains(where: \.isEnabled) {
            let placed = PlacedFiles(records: await workspace.log.records)
            let new = files.filter { !placed.contains($0) }
            guard !new.isEmpty, let plans = try? await planner(in: workspace).plan(files: new, rules: folder.rules)
            else { return }
            // Reading documents takes a while. If the rules or folders changed meanwhile, start over.
            guard let latest = readyFolder(folderID), latest.rules == folder.rules, allowsAll(plans) else { continue }
            await run(plans, rules: folder.rules, in: workspace)
            let held = plans.filter(\.isWaitingForAccess).map(\.file)
            if !held.isEmpty { waitingFiles[folderID, default: []].formUnion(held) }
            return
        }
    }

    /// Tries again with new files that were held back because a destination was not allowed.
    func sortWaiting() {
        let waiting = waitingFiles
        waitingFiles = [:]
        for (folderID, files) in waiting {
            Task { await sortNew(files.sorted { $0.path < $1.path }, in: folderID) }
        }
    }

    /// What sorting the files already in the folder would do. Changes nothing.
    func plansForSorting(_ folderID: String) async -> [FilePlan] {
        guard let workspace, let folder = readyFolder(folderID) else { return [] }
        let placed = PlacedFiles(records: await workspace.log.records, includingUndone: false)
        let plans = try? await planner(in: workspace).plan(folder: folder.url, rules: folder.rules)
        return (plans ?? []).filter { plan in
            switch plan.outcome {
            case .noMatch: false
            case .held: true
            case .planned(_, let steps): !steps.isEmpty && !placed.contains(plan.file)
            }
        }
    }

    /// Carries out exactly the plans that were shown. Files that changed since are skipped.
    func sort(_ plans: [FilePlan], in folderID: String) async {
        guard let workspace, let folder = readyFolder(folderID), allowsAll(plans) else { return }
        await run(plans, rules: folder.rules, in: workspace)
    }

    private func run(_ plans: [FilePlan], rules: [Rule], in workspace: Workspace) async {
        do {
            _ = try await workspace.executor.run(plans, rules: rules, mode: .live)
        } catch {
            problem = .logNotSaved
        }
        await activity.refresh()
    }

    private func planner(in workspace: Workspace) -> Planner {
        Planner(classifier: workspace.classifier, allowed: library?.allowed ?? .all)
    }

    private func readyFolder(_ id: String) -> WatchedFolder? {
        folders.first { $0.id == id && $0.access == .ready }
    }

    private func allowsAll(_ plans: [FilePlan]) -> Bool {
        let allowed = library?.allowed ?? .all
        return plans.allSatisfy { plan in
            guard case .planned(_, let steps) = plan.outcome else { return true }
            return steps.allSatisfy { step in
                switch step {
                case .move(let from, let to), .copy(let from, let to), .rename(let from, let to):
                    allowed.contains(from) && allowed.contains(to)
                case .addTags(_, let file), .moveToTrash(let file): allowed.contains(file)
                }
            }
        }
    }
}

private extension FilePlan {
    var isWaitingForAccess: Bool {
        if case .held(_, .folderNotAllowed) = outcome { true } else { false }
    }
}
