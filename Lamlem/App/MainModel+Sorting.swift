import Foundation
import LamlemCore

extension MainModel {
    /// Sorts files that just arrived. Files Lamlem put there itself are left alone.
    func sortNew(_ files: [URL], in folderID: String) async {
        activity.filesArrived()
        guard isAutomatic(folderID) else { return findSuggestions() }
        await sort(files, in: folderID, ageRules: nil)
        saveWaiting()
        findSuggestions()
    }

    /// Tries again with new files held back by a pause, their age or a destination that was not allowed.
    func sortWaiting() {
        retryAgain = true
        guard retry == nil else { return }
        retry = Task {
            while retryAgain {
                retryAgain = false
                await retryWaiting()
            }
            retry = nil
        }
    }

    private func retryWaiting() async {
        guard workspace != nil, !isPaused, !waiting.entries.isEmpty else { return }
        waiting.keepFolders(Set(folders.map(\.id)))
        for folder in folders where folder.access == .ready && isAutomatic(folder.id) {
            waiting.tidy(folder.id, rules: folder.rules)
            let entries = waiting.entries.filter { $0.folderID == folder.id }
            for (ageRules, group) in Dictionary(grouping: entries, by: \.ageRules) {
                await sort(group.map(\.url).sorted { $0.path < $1.path }, in: folder.id, ageRules: ageRules)
            }
        }
        saveWaiting()
    }

    private func sort(_ files: [URL], in folderID: String, ageRules: Set<UUID>?) async {
        guard let workspace else { return }
        while !isPaused, let folder = readyFolder(folderID), folder.rules.contains(where: \.isEnabled) {
            let placed = PlacedFiles(records: await workspace.log.records)
            let new = files.filter { !placed.contains($0) }
            let planner = planner(in: workspace)
            guard var plans = try? await planner.plan(files: new, rules: folder.rules),
                  let aging = try? await planner.waitingForAge(
                    plans.filter { $0.outcome == .noMatch }.map(\.file), rules: folder.rules)
            else { return }
            if let ageRules { plans = plans.filter { $0.ruleID.map(ageRules.contains) ?? false } }
            // Reading documents takes a while. If the rules or folders changed meanwhile, start over.
            guard !isPaused, let latest = readyFolder(folderID), latest.rules == folder.rules, allowsAll(plans)
            else { continue }
            await run(plans, rules: folder.rules, in: workspace)

            waiting.remove(files, in: folderID)
            waiting.add(plans.filter(\.isWaitingForAccess).map(\.file), in: folderID, ageRules: ageRules)
            for (file, rules) in aging {
                let rules = ageRules.map(rules.intersection) ?? rules
                if !rules.isEmpty { waiting.add([file], in: folderID, ageRules: rules) }
            }
            return
        }
        // Files waiting for their age keep waiting while their rule is off.
        if isPaused || ageRules != nil {
            waiting.add(files, in: folderID, ageRules: ageRules)
        } else {
            waiting.remove(files, in: folderID)
        }
    }

    /// What sorting the files already in the folder would do, without looking inside for Smart sorting or People. Changes nothing.
    func plansForSorting(_ folderID: String) async -> [FilePlan] {
        guard let workspace, let folder = readyFolder(folderID) else { return [] }
        let placed = PlacedFiles(records: await workspace.log.records, includingUndone: false)
        let plans = try? await planner(in: workspace, isPreview: true).plan(folder: folder.url, rules: folder.rules)
        return (plans ?? []).filter { plan in
            switch plan.outcome {
            case .noMatch: false
            case .held: true
            case .planned(_, let steps): !steps.isEmpty && !placed.contains(plan.file)
            }
        }
    }

    /// Carries out exactly the plans that were shown. Files that changed since are skipped.
    /// Returns nil when nothing was done.
    func sort(_ plans: [FilePlan], in folderID: String) async -> RunReport? {
        guard let workspace, let folder = readyFolder(folderID), allowsAll(plans) else { return nil }
        let byHand = Rule.byHand(name: String(localized: "Chosen by you"))
        let report = await run(plans, rules: folder.rules + [byHand], in: workspace)
        findSuggestions()
        return report
    }

    @discardableResult
    private func run(_ plans: [FilePlan], rules: [Rule], in workspace: Workspace) async -> RunReport? {
        var report: RunReport?
        do {
            report = try await workspace.executor.run(plans, rules: rules, mode: .live)
        } catch {
            problem = .logNotSaved
        }
        await activity.refresh()
        return report
    }

    func planner(in workspace: Workspace, isPreview: Bool = false) -> Planner {
        Planner(classifier: workspace.classifier, allowed: library?.allowed ?? .all, chooser: workspace.chooser,
                learned: learned, people: peopleFinder, isPreview: isPreview)
    }

    var peopleFinder: PeopleFinder? {
        faceReader.map { PeopleFinder(book: people, reader: $0) }
    }

    func readyFolder(_ id: String) -> WatchedFolder? {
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
