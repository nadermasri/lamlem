import Foundation
import LamlemCore
import Observation

/// The files in a folder with what will happen to each, before anything does.
@MainActor
@Observable
final class Review {
    struct Item: Identifiable {
        let url: URL
        /// What the rules say. Nil until the file has been checked.
        var plan: FilePlan?
        /// What the user chose instead.
        var choice: FilePlan?
        var isLeft = false

        var id: URL { url }

        /// Nil when the file stays where it is.
        var change: FilePlan? {
            guard !isLeft, let plan = choice ?? plan, case .planned(_, let steps) = plan.outcome, !steps.isEmpty
            else { return nil }
            return plan
        }

        var goesToTrash: Bool {
            guard case .planned(_, let steps) = change?.outcome else { return false }
            return steps.contains { if case .moveToTrash = $0 { true } else { false } }
        }
    }

    enum Filter: CaseIterable, Identifiable {
        case all, changing, staying

        var id: Self { self }
    }

    private(set) var items: [Item] = []
    private(set) var isChecking = true
    var filter = Filter.all
    var search = ""
    var selection: Set<URL> = []
    private(set) var recentFolders: [URL] = []

    var changes: [FilePlan] { items.compactMap(\.change) }
    var trashCount: Int { items.count(where: \.goesToTrash) }
    var checkedCount: Int { items.count { $0.plan != nil } }

    var shown: [Item] {
        items.filter { item in
            let fits = switch filter {
            case .all: true
            case .changing: item.change != nil
            case .staying: item.change == nil
            }
            return fits && (search.isEmpty || item.url.lastPathComponent.localizedStandardContains(search))
        }
    }

    /// Shows the files at once, then fills in what the rules say, since reading documents takes a while.
    func load(_ folderID: String, from model: MainModel) async {
        items = await model.filesToReview(folderID).map { Item(url: $0) }
        await model.review(items.map(\.url), in: folderID) { plan in
            guard let index = items.firstIndex(where: { $0.url == plan.file }) else { return }
            items[index].plan = plan
        }
        isChecking = false
    }

    func toggle(_ url: URL) {
        if selection.remove(url) == nil { selection.insert(url) }
    }

    func leave(_ urls: Set<URL>) {
        update(urls) {
            $0.isLeft = true
            $0.choice = nil
        }
    }

    /// Goes back to what the rules say.
    func followRules(_ urls: Set<URL>) {
        update(urls) {
            $0.isLeft = false
            $0.choice = nil
        }
    }

    func choose(_ action: LamlemCore.Action, for urls: Set<URL>, model: MainModel) async {
        if case .move(let folder) = action {
            recentFolders = ([folder] + recentFolders.filter { $0 != folder }).prefix(5).map(\.self)
        }
        for url in urls {
            guard let plan = await model.plan(url, choosing: action) else { continue }
            update([url]) {
                $0.isLeft = false
                $0.choice = plan
            }
        }
    }

    private func update(_ urls: Set<URL>, _ change: (inout Item) -> Void) {
        for index in items.indices where urls.contains(items[index].url) { change(&items[index]) }
        selection.subtract(urls)
    }
}
