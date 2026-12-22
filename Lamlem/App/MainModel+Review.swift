import Foundation
import LamlemCore

extension MainModel {
    /// Everything in the folder that a rule could touch, screenshots and unknown files included.
    func filesToReview(_ folderID: String) async -> [URL] {
        guard let folder = readyFolder(folderID) else { return [] }
        return await Self.list(folder.url)
    }

    @concurrent
    private nonisolated static func list(_ folder: URL) async -> [URL] {
        ((try? FileInspector.files(in: folder)) ?? []).filter { FileInspector.inspect($0) != nil }
    }

    /// Checks one file after another and hands over each answer as it comes. Changes nothing.
    func review(_ files: [URL], in folderID: String, onPlan: (FilePlan) -> Void) async {
        guard let workspace, let folder = readyFolder(folderID) else { return }
        let placed = PlacedFiles(records: await workspace.log.records, includingUndone: false)
        let planner = planner(in: workspace)
        var reservations = Reservations()
        for url in files {
            guard !Task.isCancelled else { return }
            guard let file = FileInspector.inspect(url) else { continue }
            var plan = await planner.plan(file: file, rules: folder.rules, reservations: &reservations)
            if placed.contains(url) { plan.outcome = .noMatch }
            onPlan(plan)
        }
    }

    func plan(_ url: URL, choosing action: LamlemCore.Action) async -> FilePlan? {
        guard let workspace else { return nil }
        return await planner(in: workspace).plan(url, choosing: action)
    }
}
