import SwiftUI

struct SidebarView: View {
    @Bindable var model: MainModel

    var body: some View {
        List(selection: $model.sidebarSelection) {
            Section("Watching") {
                ForEach(model.folders) { folder in
                    Label {
                        Text(verbatim: folder.name)
                    } icon: {
                        Image(systemName: folder.access == .ready ? folder.symbol : "exclamationmark.triangle")
                    }
                    .accessibilityHint(folder.access == .ready ? Text(verbatim: "") : Text("Lamlem cannot open it"))
                    .tag(SidebarItem.folder(folder.id))
                    .contextMenu {
                        if model.library != nil {
                            Button("Remove folder", role: .destructive) { model.removing = folder }
                        }
                    }
                }
                if model.library != nil {
                    Button("Add folder", systemImage: "plus") { Task { await model.addFolder() } }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                }
            }
            Section("Library") {
                Label("Activity", systemImage: "clock")
                    .tag(SidebarItem.activity)
                Label("Undo", systemImage: "arrow.uturn.backward")
                    .tag(SidebarItem.undo)
            }
        }
    }
}
