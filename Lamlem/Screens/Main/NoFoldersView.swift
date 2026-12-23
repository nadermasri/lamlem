import SwiftUI

struct NoFoldersView: View {
    let model: MainModel

    var body: some View {
        ContentUnavailableView {
            Label("No folders yet", systemImage: "folder.badge.plus")
        } description: {
            Text("Choose a folder that gets messy, such as Downloads, and Lamlem shows you how it would tidy it.")
        } actions: {
            Button("Get started") { model.isChoosingPlaces = true }
                .buttonStyle(.borderedProminent)
        }
    }
}
