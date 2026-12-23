import LamlemCore
import SwiftUI

struct MainWindow: View {
    static let id = "main"

    @Bindable var model: MainModel

    var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .safeAreaInset(edge: .bottom) {
                    if model.isPaused { PauseControl(model: model).padding(Spacing.s) }
                }
                .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 280)
        } detail: {
            detail
                .frame(minWidth: 400)
                .navigationTitle(Text(verbatim: AppInfo.displayName))
                .inspector(isPresented: $model.isInspectorVisible) {
                    RuleInspector(model: model)
                        .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
                }
                .toolbar {
                    Button("Starter packs", systemImage: "square.stack.3d.up") { model.isShowingPacks = true }
                        .disabled(model.folders.isEmpty)
                    Button("Smart sorting", systemImage: "sparkles") { model.choosingSmartFolders = model.selectedFolder }
                        .help("Let Lamlem look inside each file and pick the folder")
                        .disabled(model.selectedFolder?.access != .ready)
                    Button("People", systemImage: "person.crop.square") { model.namingPeople = model.selectedFolder }
                        .help("Suggest a folder for photos of people you name")
                        .disabled(model.selectedFolder?.access != .ready)
                    Button("My folders", systemImage: "folder.badge.gearshape") { model.filing = model.selectedFolder }
                        .help("Tell Lamlem how you organize your files")
                        .disabled(model.selectedFolder?.access != .ready)
                    Button("New rule", systemImage: "plus") { model.newRule() }
                        .disabled(model.selectedFolder == nil)
                    Button("Show or hide inspector", systemImage: "sidebar.trailing") {
                        model.isInspectorShown.toggle()
                    }
                    .disabled(model.selectedFolder == nil)
                }
        }
        .frame(minWidth: 900, minHeight: 520)
        .task { await model.load() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshFolders()
        }
        .sheet(item: $model.editing) { RuleEditor(model: model, editing: $0) }
        .sheet(item: $model.dryRun) { DryRunView(model: model, rule: $0) }
        .sheet(item: $model.sorting) { ReviewView(model: model, folder: $0) }
        .sheet(item: $model.choosingSmartFolders) { SmartSetup(model: model, folder: $0) }
        .sheet(item: $model.namingPeople) { PeopleSetup(model: model, folder: $0) }
        .sheet(item: $model.filing) { FilingSetup(model: model, folder: $0) }
        .sheet(isPresented: $model.isShowingPacks) { PacksSheet(model: model) }
        .sheet(isPresented: $model.isShowingWelcome) { WelcomeView(model: model) }
        .modifier(MainAlerts(model: model))
    }

    @ViewBuilder
    private var detail: some View {
        if let folder = model.selectedFolder {
            RuleListView(model: model, folder: folder)
        } else if model.sidebarSelection == nil {
            NoFoldersView(model: model)
        } else {
            let undoableOnly = model.sidebarSelection == .undo
            ActivityView(model: model.activity, undoableOnly: undoableOnly)
                .id(undoableOnly)
        }
    }
}
