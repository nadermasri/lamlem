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
        case rulesNotSaved, rulesNotRead, notReady
    }

    let activity = ActivityModel()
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
    var problem: Problem?

    private let isPreview: Bool
    private var workspace: Workspace?
    private var preferences: Preferences

    init(selection: SidebarItem = .folder("downloads"), isPreview: Bool = false) {
        sidebarSelection = selection
        self.isPreview = isPreview
        preferences = Preferences(isPreview: isPreview)
    }

    // MARK: Loading

    func load() async {
        guard workspace == nil else { return }
        do {
            let workspace = try Workspace(isPreview: isPreview)
            self.workspace = workspace
            let defaults = SampleRules(workspace: workspace)
            folders = Self.folders(in: workspace, defaults: defaults)
            loadRules(from: workspace)
            selectWatchedFolder()
            selectedRuleID = selectedFolder?.rules.first?.id
            try await workspace.seed(defaults)
            await activity.use(workspace)
            isShowingWelcome = !preferences.hasFinishedWelcome
        } catch {
            problem = .notReady
        }
    }

    private static func folders(in workspace: Workspace, defaults: SampleRules) -> [WatchedFolder] {
        [
            WatchedFolder(
                id: "downloads", name: "Downloads", symbol: "arrow.down.circle", url: workspace.folder("Downloads"),
                rules: [defaults.invoices, defaults.installers, defaults.photos],
                suggestion: .init(message: "You often download slides named “Lecture”. Keep them together?",
                                  rule: defaults.lectures)),
            WatchedFolder(id: "desktop", name: "Desktop", symbol: "menubar.dock.rectangle",
                          url: workspace.folder("Desktop"), rules: [defaults.oldFiles]),
            WatchedFolder(id: "screenshots", name: "Screenshots", symbol: "camera.viewfinder",
                          url: workspace.folder("Screenshots"), rules: [])
        ]
    }

    /// A new install has no rules. Previews keep the sample ones.
    private func loadRules(from workspace: Workspace) {
        guard !isPreview else { return }
        for index in folders.indices { folders[index].rules = [] }
        do {
            guard let saved = try workspace.store.load() else { return }
            for index in folders.indices { folders[index].rules = saved[folders[index].id] ?? [] }
        } catch {
            problem = .rulesNotRead
        }
    }

    // MARK: Selection

    var isInspectorVisible: Bool {
        get { isInspectorShown && selectedFolder != nil }
        set { if selectedFolder != nil { isInspectorShown = newValue } }
    }

    var isShowingSheet: Bool {
        editing != nil || dryRun != nil || deleting != nil || isShowingPacks || isShowingWelcome
    }

    var selectedFolder: WatchedFolder? {
        guard case .folder(let id) = sidebarSelection else { return nil }
        return folders.first { $0.id == id }
    }

    var selectedRule: Rule? {
        selectedFolder?.rules.first { $0.id == selectedRuleID }
    }

    /// Paths in rules are shown and typed relative to this folder.
    var base: URL { workspace?.root ?? FileManager.default.homeDirectoryForCurrentUser }

    var canReadDocuments: Bool { workspace?.classifier != nil }

    // MARK: Watched folders

    var watchedFolders: [WatchedFolder] { folders.filter { isWatched($0.id) } }

    func isWatched(_ folderID: String) -> Bool {
        !preferences.unwatchedFolders.contains(folderID)
    }

    func setWatched(_ folderID: String, _ isWatched: Bool) {
        if isWatched {
            preferences.unwatchedFolders.remove(folderID)
        } else {
            preferences.unwatchedFolders.insert(folderID)
        }
        selectWatchedFolder()
    }

    func finishWelcome() {
        preferences.hasFinishedWelcome = true
    }

    private func selectWatchedFolder() {
        if case .folder(let id) = sidebarSelection, isWatched(id) { return }
        if sidebarSelection == .activity || sidebarSelection == .undo { return }
        sidebarSelection = watchedFolders.first.map { .folder($0.id) } ?? .activity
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
            if let index = folders.firstIndex(where: { $0.suggestion?.rule.id == rule.id }) {
                folders[index].suggestion = nil
            }
        }
        return saved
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

    private func changeSelected(_ body: (inout [Rule]) -> Void) {
        if let id = selectedFolder?.id { _ = change(id, body) }
    }

    /// Saves first, so the window never shows a change that would be lost.
    private func change(_ folderID: String, _ body: (inout [Rule]) -> Void) -> Bool {
        guard let index = folders.firstIndex(where: { $0.id == folderID }), let workspace else { return false }
        var changed = folders
        body(&changed[index].rules)
        do {
            try workspace.store.save(Dictionary(uniqueKeysWithValues: changed.map { ($0.id, $0.rules) }))
            folders = changed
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
        rules = StarterPack.adding(new, to: rules)
        let ids = Set(tested.map(\.id))
        let plans = try? await Planner(classifier: workspace.classifier).plan(folder: folder.url, rules: rules)
        return (plans ?? []).filter { $0.ruleID.map(ids.contains) ?? false }
    }

    // MARK: Counts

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
