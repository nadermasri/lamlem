import SwiftUI

struct SidebarView: View {
    @Bindable var model: MainModel

    var body: some View {
        List(selection: $model.sidebarSelection) {
            Section("Watching") {
                ForEach(model.watchedFolders) { folder in
                    Label(folder.name, systemImage: folder.symbol)
                        .tag(SidebarItem.folder(folder.id))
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
