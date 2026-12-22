import SwiftUI

@main
struct LamlemApp: App {
    @State private var model = MainModel(mode: Self.mode)
    @State private var updater = Updater()

    private static var mode: MainModel.Mode {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "sampleFiles") { return .sample }
        #endif
        return .real
    }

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
        Settings {
            SettingsView(model: model)
        }
    }
}
