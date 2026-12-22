import SwiftUI

@main
struct LamlemApp: App {
    @State private var model = MainModel()
    @State private var updater = Updater()

    var body: some Scene {
        Window(Text(verbatim: AppInfo.displayName), id: "main") {
            MainWindow(model: model)
        }
        .defaultSize(width: 1100, height: 700)
        .commands {
            SidebarCommands()
            InspectorCommands()
            RuleCommands(model: model)
            UndoCommands(model: model)
            UpdateCommands(updater: updater)
        }
    }
}
