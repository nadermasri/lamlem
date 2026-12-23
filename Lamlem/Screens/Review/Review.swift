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

        /// A folder the user is asked about.
        var suggestion: (folder: URL, isNew: Bool)? {
            guard !isLeft, choice == nil, case .held(_, let reason) = plan?.outcome else { return nil }
            return switch reason {
            case .suggestsFolder(let folder, let isNew): (folder, isNew)
            case .suggestsPerson(_, let folder): (folder, false)
            default: nil
            }
        }

        /// Shows someone, so the user decides.
        var isAboutPeople: Bool {
            guard case .held(_, let reason) = plan?.outcome else { return false }
            return switch reason {
            case .suggestsPerson, .severalPeople, .unknownPerson: true
            default: false
            }
        }

        /// Where the user is moving it themselves.
        var chosenFolder: URL? {
            guard !isLeft, case .planned(_, let steps) = choice?.outcome, case .move(_, let target) = steps.last
            else { return nil }
            return target.deletingLastPathComponent()
        }

        var isAsking: Bool { suggestion != nil || !isLeft && choice == nil && isAboutPeople }

        var goesToTrash: Bool {
            guard case .planned(_, let steps) = change?.outcome else { return false }
            return steps.contains { if case .moveToTrash = $0 { true } else { false } }
        }
    }

    enum Filter: CaseIterable, Identifiable {
        case all, changing, asking, staying

        var id: Self { self }
    }

    private(set) var items: [Item] = []
    private(set) var isChecking = true
    var filter = Filter.all
    var search = ""
    var selection: Set<URL> = []
    /// A suggested new folder that is getting another name.
    var renaming: URL?
    private(set) var recentFolders: [URL] = []

    var changes: [FilePlan] { items.compactMap(\.change) }
    var trashCount: Int { items.count(where: \.goesToTrash) }
    var checkedCount: Int { items.count { $0.plan != nil } }

    var shown: [Item] {
        items.filter { item in
            let fits = switch filter {
            case .all: true
            case .changing: item.change != nil
            case .asking: item.isAsking
            case .staying: item.change == nil && !item.isAsking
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

    func accept(_ urls: Set<URL>, model: MainModel) async {
        let accepted = items.filter { urls.contains($0.id) }.compactMap { item in item.suggestion.map { (item.id, $0.folder) } }
        for (url, folder) in accepted { await choose(.move(to: folder), for: [url], model: model) }
    }

    /// Every file that was meant for the new folder follows it to the new name.
    func rename(_ folder: URL, to name: String, model: MainModel) async {
        var name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacing("/", with: "-").replacing(":", with: "-")
        while name.hasPrefix(".") { name.removeFirst() }
        guard !name.isEmpty, name.utf8.count <= 200 else { return }
        let target = folder.deletingLastPathComponent().appending(path: name, directoryHint: .isDirectory)
        await choose(.move(to: target), for: Set(items.filter { $0.suggestion?.folder == folder }.map(\.id)), model: model)
    }

    /// Where the user put files themselves, for next time.
    var lessons: [(about: String, folder: URL)] {
        items.compactMap { item in
            // Who is in a photo says nothing about where similar photos go.
            guard !item.isAboutPeople, let folder = item.chosenFolder else { return nil }
            return (item.plan?.about ?? item.url.deletingPathExtension().lastPathComponent, folder)
        }
    }

    var placedPhotos: [(photo: URL, folder: URL)] {
        items.compactMap { item in item.isAboutPeople ? item.chosenFolder.map { (item.url, $0) } : nil }
    }

    private func update(_ urls: Set<URL>, _ change: (inout Item) -> Void) {
        for index in items.indices where urls.contains(items[index].url) { change(&items[index]) }
        selection.subtract(urls)
    }
}
