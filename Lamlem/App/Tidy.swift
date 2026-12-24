import Foundation
import LamlemCore
import Observation

/// One folder being cleaned up: what could happen to each file, in groups the user can accept at once.
/// Nothing on disk changes until then.
@MainActor
@Observable
final class Tidy {
    struct Item: Identifiable {
        enum State {
            case checking
            case ready(TidyKind, FilePlan)
            case asking(FilePlan?)
            /// Needs a folder that Lamlem may not use yet.
            case blocked(URL)
            /// Nothing to do: kept by the user, or put here by Lamlem.
            case settled
        }

        let file: FileInfo
        let identity: FileIdentity?
        var state = State.checking
        /// For an extra copy, the file that stays.
        var original: URL?
        /// The user took it out of its group.
        var isLeftOut = false
        /// The user put something like it away before.
        var isFamiliar = false

        var id: URL { file.url }

        var plan: FilePlan? {
            switch state {
            case .ready(_, let plan): plan
            case .asking(let plan): plan
            default: nil
            }
        }

        var suggestion: (folder: URL, isNew: Bool)? {
            guard !isLeftOut, case .held(_, let reason) = plan?.outcome else { return nil }
            return switch reason {
            case .suggestsFolder(let folder, let isNew): (folder, isNew)
            case .suggestsPerson(_, let folder): (folder, false)
            default: nil
            }
        }
    }

    struct Group: Identifiable {
        let kind: TidyKind
        var items: [Item]

        var id: TidyKind { kind }
    }

    /// A group that was carried out, until it is undone or the app quits.
    struct Done: Identifiable {
        let id: UUID
        let kind: TidyKind
        let count: Int
        let failures: Int
    }

    let folderID: String
    var items: [Item] = []
    var done: [Done] = []
    private(set) var isChecking = true
    var isWorking = false
    /// New names for suggested folders.
    var newNames: [URL: String] = [:]
    /// Where accepted files went, since a copy is only thrown away while its original is still there.
    var locations: [URL: URL] = [:]
    /// The unsure file on screen, and those to come back to later.
    var askedAbout: URL?
    var skipped: [URL] = []
    /// Ask about every file, also those Lamlem has no idea about.
    var isGoingThroughAll = false

    private var rules: [Rule] = []
    private var generation = 0
    private let copyFinder = CopyFinder()

    init(folderID: String) {
        self.folderID = folderID
    }

    // MARK: What is shown

    /// A new folder for a single file is a question, not a group.
    var groups: [Group] {
        var groups: [Group] = []
        var positions: [TidyKind: Int] = [:]
        for item in items {
            guard case .ready(let kind, _) = item.state else { continue }
            if let position = positions[kind] {
                groups[position].items.append(item)
            } else {
                positions[kind] = groups.count
                groups.append(Group(kind: kind, items: [item]))
            }
        }
        return groups.filter { !$0.isSingleNewFolder }.sorted { $0.kind.order < $1.kind.order }
    }

    /// Files with a guess come first, since those are answered fastest.
    var asking: [Item] {
        var perNewFolder: [TidyKind: Int] = [:]
        for case .ready(let kind, _) in items.map(\.state) { perNewFolder[kind, default: 0] += 1 }
        let open = items.filter { item in
            switch item.state {
            case .asking: true
            case .ready(.newFolder(let folder), _): perNewFolder[.newFolder(folder)] == 1
            default: false
            }
        }
        func rank(_ item: Item) -> Int {
            if let index = skipped.firstIndex(of: item.id) { return 2 + index }
            return item.suggestion == nil ? 1 : 0
        }
        return open.enumerated().sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }.map(\.element)
    }

    /// Only files with something to go on are worth a question. The others can simply stay.
    var questions: [Item] { asking.filter { isGoingThroughAll || $0.isWorthAsking } }

    var unplaced: [Item] { isGoingThroughAll ? [] : asking.filter { !$0.isWorthAsking } }

    /// Stays the same while more files are checked, unless it has no guess and another one does.
    var question: Item? {
        let questions = questions
        return questions.first { $0.id == askedAbout && $0.suggestion != nil } ?? questions.first
    }

    var blockedFolder: URL? {
        for case .blocked(let folder) in items.map(\.state) { return folder }
        return nil
    }

    var checkedCount: Int { items.count { if case .checking = $0.state { false } else { true } } }

    /// Other unsure files that can get the same answer. Those with a guess of their own are left out.
    func similar(to item: Item) -> [Item] {
        guard let likeness = item.file.likeness else { return [] }
        return asking.filter {
            $0.id != item.id && $0.file.likeness == likeness
                && ($0.suggestion == nil || $0.suggestion?.folder == item.suggestion?.folder)
        }
    }

    // MARK: Looking

    /// Brings the list in line with the folder. Fast answers come first, then files that have to be looked into.
    func refresh(from model: MainModel) async {
        generation += 1
        let mine = generation
        var isCurrent: Bool { mine == generation && !Task.isCancelled }
        guard let folder = model.readyFolder(folderID) else {
            items = []
            isChecking = false
            return
        }
        isChecking = true
        let files = await Self.files(in: folder.url)
        let placed = await model.placedFiles()
        guard isCurrent else { return }
        if folder.rules != rules {
            items = []
            rules = folder.rules
            askedAbout = nil
            skipped = []
            isGoingThroughAll = false
        }
        model.tidyKept(in: folder.url, present: files.map(\.info.url))
        merge(files, isSettled: { model.kept.contains($0) || placed?.contains($0) ?? false })
        await findCopies(files.map(\.info), model: model, isCurrent: { isCurrent })
        guard isCurrent else { return }
        await check(from: model, lookingInside: false, isCurrent: { isCurrent })
        guard isCurrent else { return }
        await check(from: model, lookingInside: true, isCurrent: { isCurrent })
        guard isCurrent else { return }
        isChecking = false
        if asking.allSatisfy(\.isWorthAsking) { isGoingThroughAll = false }
    }

    private typealias Listed = (info: FileInfo, identity: FileIdentity?)

    /// Newest first, since those are the ones people remember.
    @concurrent
    private nonisolated static func files(in folder: URL) async -> [(info: FileInfo, identity: FileIdentity?)] {
        ((try? FileInspector.files(in: folder)) ?? []).compactMap(FileInspector.inspect)
            .sorted { $0.added > $1.added }.map { ($0, FileIdentity.of($0.url)) }
    }

    private func merge(_ files: [Listed], isSettled: (URL) -> Bool) {
        let known = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        items = files.map { info, identity in
            var item = Item(file: info, identity: identity)
            if let old = known[info.url], old.identity == identity { item = old }
            if isSettled(info.url) {
                item.state = .settled
                return item
            }
            switch item.state {
            case .settled, .blocked: item.state = .checking
            default: break
            }
            if let original = item.original, location(of: original) == nil {
                item.original = nil
                item.state = .checking
            }
            return item
        }
    }

    func location(of file: URL) -> URL? {
        [file, locations[file]].compactMap(\.self).first { FileIdentity.of($0) != nil }
    }

    private func findCopies(_ files: [FileInfo], model: MainModel, isCurrent: () -> Bool) async {
        let copies = await copyFinder.copies(among: files)
        for (copy, original) in copies {
            guard let plan = await model.plan(copy, choosing: .moveToTrash), isCurrent() else { continue }
            update(copy) { item in
                if case .settled = item.state { return }
                guard !item.isLeftOut else { return }
                item.original = original
                item.state = .ready(.copies, plan)
            }
        }
    }

    private func check(from model: MainModel, lookingInside: Bool, isCurrent: () -> Bool) async {
        guard let planner = model.tidyPlanner(lookingInside: lookingInside) else { return }
        var reservations = Reservations()
        let places = model.places
        for item in items {
            guard case .checking = item.state else { continue }
            let plan = await planner.plan(file: item.file, rules: rules, reservations: &reservations)
            guard isCurrent() else { return }
            if case .held(_, .notChecked) = plan.outcome { continue }
            var state = Self.state(for: plan, places: places)
            if case .asking = state, plan.outcome == .noMatch, item.file.isOldInstaller(),
               let trash = await model.plan(item.id, choosing: .moveToTrash) {
                state = .ready(.installers, trash)
            }
            guard isCurrent() else { return }
            let isFamiliar = !model.learned.folders(like: [item.file.baseName, plan.about ?? ""].joined(separator: " "), count: 1).isEmpty
            update(item.id) {
                $0.state = state
                $0.isFamiliar = isFamiliar
            }
        }
    }

    private static func state(for plan: FilePlan, places: [URL]) -> Item.State {
        switch plan.outcome {
        case .planned(_, let steps) where steps.isEmpty: return .settled
        case .held(_, .folderNotAllowed(let folder)): return .blocked(folder)
        default: return plan.tidyKind(places: places).map { .ready($0, plan) } ?? .asking(plan)
        }
    }

    func update(_ url: URL, _ change: (inout Item) -> Void) {
        if let index = items.firstIndex(where: { $0.id == url }) { change(&items[index]) }
    }
}

extension Tidy.Group {
    var isSingleNewFolder: Bool {
        if case .newFolder = kind { items.count == 1 } else { false }
    }
}

private extension TidyKind {
    /// Places first, then new ones, then what goes to the Trash.
    var order: Int {
        switch self {
        case .folder: 0
        case .changes: 1
        case .newFolder: 2
        case .copies: 3
        case .installers: 4
        case .trash: 5
        }
    }
}
