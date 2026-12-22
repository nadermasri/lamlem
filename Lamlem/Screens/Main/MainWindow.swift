import SwiftUI

struct MainWindow: View {
    @Bindable var model: MainModel
    let activity: ActivityModel

    var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 280)
        } detail: {
            detail
                .frame(minWidth: 400)
                .navigationTitle(Text(verbatim: AppInfo.displayName))
                .inspector(isPresented: $model.isInspectorVisible) {
                    RuleInspector(rule: model.selectedRule)
                        .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
                }
                .toolbar {
                    Button("New rule", systemImage: "plus") {}
                        .keyboardShortcut("n")
                        .disabled(model.selectedFolder == nil)
                    Button("Show or hide inspector", systemImage: "sidebar.trailing") {
                        model.isInspectorShown.toggle()
                    }
                    .disabled(model.selectedFolder == nil)
                }
        }
        .frame(minWidth: 900, minHeight: 520)
    }

    @ViewBuilder
    private var detail: some View {
        if let folder = model.selectedFolder {
            RuleListView(model: model, folder: folder)
        } else {
            let undoableOnly = model.sidebarSelection == .undo
            ActivityView(model: activity, undoableOnly: undoableOnly)
                .id(undoableOnly)
        }
    }
}
