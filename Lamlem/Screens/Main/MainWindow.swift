import SwiftUI

struct MainWindow: View {
    @Bindable var model: MainModel

    var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 280)
        } detail: {
            detail
                .frame(minWidth: 400)
                .navigationTitle(Text(verbatim: AppInfo.displayName))
                .inspector(isPresented: $model.isInspectorShown) {
                    RuleInspector(rule: model.selectedRule)
                        .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
                }
                .toolbar {
                    Button("New rule", systemImage: "plus") {}
                        .keyboardShortcut("n")
                    Button("Show or hide inspector", systemImage: "sidebar.trailing") {
                        model.isInspectorShown.toggle()
                    }
                }
        }
        .frame(minWidth: 900, minHeight: 520)
    }

    @ViewBuilder
    private var detail: some View {
        if let folder = model.selectedFolder {
            RuleListView(model: model, folder: folder)
        } else if model.sidebarSelection == .undo {
            ContentUnavailableView(
                "Nothing to undo",
                systemImage: "arrow.uturn.backward.circle",
                description: Text("Every change Lamlem makes will be listed here.")
            )
        } else {
            ContentUnavailableView(
                "No activity yet",
                systemImage: "clock",
                description: Text("Sorted files will appear here, grouped by day.")
            )
        }
    }
}
