import SwiftUI

@main
struct LamlemApp: App {
    @State private var model = MainModel()
    @State private var activity = ActivityModel()

    var body: some Scene {
        WindowGroup {
            MainWindow(model: model, activity: activity)
                .task { await activity.load() }
        }
        .defaultSize(width: 1100, height: 700)
        .commands {
            SidebarCommands()
            InspectorCommands()
            CommandGroup(replacing: .undoRedo) {
                Button("Undo last change") {
                    // Shows the result, wherever the user was.
                    if model.selectedFolder != nil { model.sidebarSelection = .activity }
                    Task { await activity.undoLast() }
                }
                .keyboardShortcut("z")
                .disabled(activity.latestUndoable == nil || activity.isBusy)
            }
        }
    }
}
