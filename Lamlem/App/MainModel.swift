import Foundation
import LamlemCore
import SwiftUI

enum SidebarItem: Hashable {
    case folder(String)
    case activity
    case undo
}

@MainActor
@Observable
final class MainModel {
    struct Editing: Identifiable {
        let id = UUID()
        let rule: Rule
        let folderID: String
        let isNew: Bool
    }

    enum Problem {
        case rulesNotSaved, rulesNotRead, notReady, logNotSaved, folderNotSaved, wrongFolder, foldersNotRead
    }

    enum Mode {
        case real, sample, preview
    }

    let activity = ActivityModel()
    var notifications: SummaryNotifications?
    private(set) var folders: [WatchedFolder] = []
    var sidebarSelection: SidebarItem? {
        didSet { selectedRuleID = selectedFolder?.rules.first?.id }
    }
    var selectedRuleID: UUID?
    var isInspectorShown = true
    var editing: Editing?
    var dryRun: Rule?
    var deleting: Rule?
    var isShowingPacks = false
    var isShowingWelcome = false
    var isChoosingPlaces = false
    var isShowingHistory = false
    /// The rules window. While it is open, messages appear there.
    var isAdvancedOpen = false
    var cleaningID: String?
    var filing: WatchedFolder?
    var learned = LearnedChoices()
    var namingPeople: WatchedFolder?
    var people = PeopleBook()
    /// Nil until the user adds the face model.
    var faceReader: (any FaceReading)?
    var tidies: [String: Tidy] = [:]
    var kept = KeptFiles()
    var recentFolders: [URL] = []
    var filingChoices: [String: [FilingGroup]] = [:]
    var removing: WatchedFolder?
    var problem: Problem?

    private(set) var library: FolderLibrary?
    private(set) var workspace: Workspace?

    private let mode: Mode
    private let sorter = FolderSorter()
    var waiting = WaitingFiles()
    private var savedWaiting = WaitingFiles()
    private var waitingStore: WaitingStore?
    var retry: Task<Void, Never>?
    var retryAgain = false
    private var ageTimer: Task<Void, Never>?
    private(set) var isLoading = false
    var pauseTimer: Task<Void, Never>?
    private var savedRules: [String: [Rule]] = [:]
    var preferences: Preferences
    var suggestions: [String: [Suggestion]] = [:]
    var suggestionSearch: Task<Void, Never>?

    init(selection: SidebarItem? = nil, mode: Mode = .preview) {
        sidebarSelection = selection
        self.mode = mode
        preferences = Preferences(isPreview: mode == .preview)
    }

    // MARK: Loading

    func load() async {
        guard workspace == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let workspace = switch mode {
            case .real: try Workspace.real()
            case .sample: try Workspace.sample(isPreview: false)
            case .preview: try Workspace.sample(isPreview: true)
            }
            if mode != .preview { loadRules(from: workspace) }
            if workspace.isSample {
                let defaults = SampleRules(workspace: workspace)
                folders = workspace.sampleFolders(defaults)
                if mode == .sample {
                    for index in folders.indices { folders[index].rules = savedRules[folders[index].id] ?? [] }
                }
                try await workspace.seed(defaults)
            } else {
                loadLibrary()
            }
            self.workspace = workspace
            // Without it, nothing is lost but the examples.
            if mode != .preview { learned = (try? workspace.learned.load()) ?? LearnedChoices() }
            if mode != .preview, Self.offersPeople { loadPeople(from: workspace) }
            if mode != .preview { kept = (try? workspace.kept.load()) ?? KeptFiles() }
            activity.allowed = { [weak self] in self?.library?.allowed ?? .all }
            activity.allow = { [weak self] in await self?.allowDestination($0) }
            await activity.use(workspace)
            foldersChanged()
            keepSortingAutomatically()
            setPause(until: preferences.pausedUntil)
            if mode != .preview { checkHourly() }
            isShowingWelcome = !preferences.hasFinishedWelcome
        } catch {
            problem = .notReady
        }
    }

    func saveWaiting() {
        guard waiting != savedWaiting, let waitingStore else { return }
        do {
            try waitingStore.save(waiting)
            savedWaiting = waiting
        } catch {
            problem = .rulesNotSaved
        }
    }

    /// Rules such as "older than 14 days" need another look as files age. Rare and flexible, to save power.
    private func checkHourly() {
        ageTimer = Task { [weak self] in
            while !Task.isCancelled {
                await self?.summarizeIfDue()
                try? await Task.sleep(for: .seconds(3600), tolerance: .seconds(300), clock: .continuous)
                self?.sortWaiting()
            }
        }
    }

    private func loadRules(from workspace: Workspace) {
        do {
            savedRules = try workspace.store.load() ?? [:]
        } catch {
            problem = .rulesNotRead
        }
    }

    private func loadLibrary() {
        guard let support = try? Workspace.supportFolder() else { return }
        let library = FolderLibrary(store: GrantStore(url: support.appending(path: "folders.json")))
        do { try library.load() } catch { problem = .foldersNotRead }
        self.library = library
        let store = WaitingStore(url: support.appending(path: "waiting.json"))
        // A damaged list only means those files wait on the Clean up screen.
        savedWaiting = (try? store.load()) ?? WaitingFiles()
        waiting = savedWaiting
        waitingStore = store
    }

    /// Brings the window and the watchers in line with the folders that can be used.
    func foldersChanged() {
        if let library {
            folders = library.entries.filter(\.grant.isWatched).map { entry in
                let id = entry.id.uuidString
                return WatchedFolder(
                    id: id, name: FileManager.default.displayName(atPath: entry.url.path),
                    symbol: symbol(for: entry.url), url: entry.url, access: entry.access,
                    rules: savedRules[id] ?? [])
            }
            sorter.watch(folders.filter { $0.access == .ready }) { [weak self] files, id in
                await self?.sortNew(files, in: id)
            } onUnavailable: { [weak self] in
                self?.refreshFolders()
            }
            Task { await activity.refresh() }
        }
        findSuggestions()
        loadFilingChoices()
        if sidebarSelection == nil || isSelectionGone {
            sidebarSelection = folders.first.map { .folder($0.id) }
        }
        if selectedRule == nil { selectedRuleID = selectedFolder?.rules.first?.id }
    }

    /// Folders can come and go while the app is in the background, for example on an external disk.
    func refreshFolders() {
        guard let library else { return }
        library.refresh()
        foldersChanged()
    }

    private var isSelectionGone: Bool {
        guard case .folder = sidebarSelection else { return false }
        return selectedFolder == nil
    }

    private func symbol(for url: URL) -> String {
        switch Destination.path(of: url, in: base) {
        case "Downloads": "arrow.down.circle"
        case "Desktop": "menubar.dock.rectangle"
        default: "folder"
        }
    }

    // MARK: Selection

    var isInspectorVisible: Bool {
        get { isInspectorShown && selectedFolder != nil }
        set { if selectedFolder != nil { isInspectorShown = newValue } }
    }

    var isShowingSheet: Bool {
        editing != nil || dryRun != nil || deleting != nil || isShowingPacks || isShowingWelcome
            || isChoosingPlaces || filing != nil || namingPeople != nil || removing != nil
    }

    var selectedFolder: WatchedFolder? {
        guard case .folder(let id) = sidebarSelection else { return nil }
        return folders.first { $0.id == id }
    }

    var selectedRule: Rule? {
        selectedFolder?.rules.first { $0.id == selectedRuleID }
    }

    /// Paths in rules are shown and typed relative to this folder.
    var base: URL { workspace?.base ?? FileManager.default.homeDirectoryForCurrentUser }

    var canReadDocuments: Bool { workspace?.classifier != nil }

    func finishWelcome() {
        preferences.hasFinishedWelcome = true
    }

    // MARK: Editing rules

    func newRule(from rule: Rule? = nil) {
        guard let folder = selectedFolder else { return }
        editing = Editing(rule: rule ?? Rule(name: "", conditions: [], actions: []), folderID: folder.id, isNew: true)
    }

    func edit(_ rule: Rule) {
        guard let folder = selectedFolder else { return }
        editing = Editing(rule: rule, folderID: folder.id, isNew: false)
    }

    /// Returns false when the rule could not be saved, so the editor can stay open.
    func save(_ rule: Rule, in folderID: String) -> Bool {
        let saved = change(folderID) { rules in
            if let index = rules.firstIndex(where: { $0.id == rule.id }) {
                rules[index] = rule
            } else {
                rules.append(rule)
            }
        }
        if saved {
            selectedRuleID = rule.id
        }
        return saved
    }

    /// For rules that pick a folder themselves. A new one goes where it does not take files from exact rules.
    func savePlacing(_ rule: Rule, in folderID: String) -> Bool {
        let saved = change(folderID) { rules in
            if let index = rules.firstIndex(where: { $0.id == rule.id }) {
                rules[index] = rule
            } else {
                rules = Self.adding([rule], to: rules)
            }
        }
        if saved { selectedRuleID = rule.id }
        return saved
    }

    private static func adding(_ new: [Rule], to rules: [Rule]) -> [Rule] {
        guard let first = new.first else { return rules }
        if first.filingSystem != nil { return new + rules }
        if first.looksInside { return Rule.adding(smart: first, to: rules) }
        return StarterPack.adding(new, to: rules)
    }

    func turnOn(_ pack: StarterPack, rules new: [Rule], in folderID: String) {
        guard !isOn(pack, in: folderID) else { return }
        _ = change(folderID) { $0 = StarterPack.adding(new, to: $0) }
        if selectedRule == nil { selectedRuleID = selectedFolder?.rules.first?.id }
    }

    func setRule(_ id: UUID, isOn: Bool) {
        changeSelected { rules in
            if let index = rules.firstIndex(where: { $0.id == id }) { rules[index].isEnabled = isOn }
        }
    }

    func moveRules(from source: IndexSet, to target: Int) {
        changeSelected { $0.move(fromOffsets: source, toOffset: target) }
    }

    func canMove(_ rule: Rule, by step: Int) -> Bool {
        guard let rules = selectedFolder?.rules, let index = rules.firstIndex(where: { $0.id == rule.id })
        else { return false }
        return rules.indices.contains(index + step)
    }

    func move(_ rule: Rule, by step: Int) {
        guard canMove(rule, by: step) else { return }
        changeSelected { rules in
            guard let index = rules.firstIndex(where: { $0.id == rule.id }) else { return }
            rules.swapAt(index, index + step)
        }
    }

    func delete(_ rule: Rule) {
        changeSelected { $0.removeAll { $0.id == rule.id } }
        if selectedRule == nil { selectedRuleID = selectedFolder?.rules.first?.id }
    }

    func removePeopleRules() {
        for folder in folders { removeRules(in: folder.id) { $0.peopleSorting != nil } }
    }

    func removeRules(in folderID: String, where isRemoved: (Rule) -> Bool) {
        guard folders.first(where: { $0.id == folderID })?.rules.contains(where: isRemoved) ?? false else { return }
        _ = change(folderID) { $0.removeAll(where: isRemoved) }
        if selectedRule == nil { selectedRuleID = selectedFolder?.rules.first?.id }
    }

    /// Forgets the rules of a folder that was removed.
    func deleteRules(in folderID: String) {
        guard let workspace, savedRules[folderID] != nil else { return }
        var remaining = savedRules
        remaining[folderID] = nil
        do {
            try workspace.store.save(remaining)
            savedRules = remaining
        } catch {
            problem = .rulesNotSaved
        }
    }

    private func changeSelected(_ body: (inout [Rule]) -> Void) {
        if let id = selectedFolder?.id { _ = change(id, body) }
    }

    /// Saves first, so the window never shows a change that would be lost.
    private func change(_ folderID: String, _ body: (inout [Rule]) -> Void) -> Bool {
        guard let index = folders.firstIndex(where: { $0.id == folderID }), let workspace else { return false }
        var changed = folders
        body(&changed[index].rules)
        do {
            var all = savedRules
            all[folderID] = changed[index].rules
            try workspace.store.save(all)
            savedRules = all
            folders = changed
            findSuggestions()
            loadFilingChoices()
            return true
        } catch {
            problem = .rulesNotSaved
            return false
        }
    }

    // MARK: Previewing

    /// What rules would do now, given the folder's other rules. Changes nothing.
    func plans(for tested: [Rule], in folderID: String) async -> [FilePlan] {
        guard let workspace, let folder = folders.first(where: { $0.id == folderID }) else { return [] }
        let tested = tested.map { rule in
            var rule = rule.tidied
            rule.isEnabled = true
            return rule
        }
        var rules = folder.rules
        for rule in tested {
            if let index = rules.firstIndex(where: { $0.id == rule.id }) { rules[index] = rule }
        }
        let new = tested.filter { rule in !rules.contains { $0.id == rule.id } }
        rules = Self.adding(new, to: rules)
        let ids = Set(tested.map(\.id))
        // Looking inside every file takes too long here, so files such a rule would look at are left out.
        let planner = Planner(classifier: workspace.classifier, chooser: workspace.chooser, people: peopleFinder, isPreview: true)
        let plans = try? await planner.plan(folder: folder.url, rules: rules)
        return (plans ?? []).filter { $0.ruleID.map(ids.contains) ?? false }
    }

    var pausedUntil: Date? {
        get { preferences.pausedUntil }
        set { preferences.pausedUntil = newValue }
    }

    // MARK: Counts

    var filesToday: Int {
        activity.filesByRule(since: Calendar.current.startOfDay(for: .now)).values.reduce(0, +)
    }

    func filesThisWeek(_ rule: Rule) -> Int {
        activity.filesByRule(since: .now.addingTimeInterval(-7 * 86_400))[rule.id] ?? 0
    }

    func filesToday(in folder: WatchedFolder) -> Int {
        activity.files(from: folder.url, since: Calendar.current.startOfDay(for: .now))
    }
}

extension FilePlan {
    var ruleID: UUID? {
        switch outcome {
        case .noMatch: nil
        case .planned(let id, _), .held(let id, _): id
        }
    }
}
