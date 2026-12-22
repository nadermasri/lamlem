import SwiftUI

struct NoFoldersView: View {
    let model: MainModel

    var body: some View {
        ContentUnavailableView {
            Label("No folders yet", systemImage: "folder.badge.plus")
        } description: {
            Text("Choose a folder, such as Downloads, and Lamlem will sort what arrives there.")
        } actions: {
            Button("Add folder") { Task { await model.addFolder() } }
                .buttonStyle(.borderedProminent)
        }
    }
}
