import SwiftUI

@main
struct LamlemApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var model: MainModel
    @State private var updater = Updater()
    @State private var loginItem = LoginItem()
    @State private var notifications: SummaryNotifications

    /// Loads here rather than in a window, since at login there is none.
    init() {
        let model = MainModel(mode: Self.mode)
        _model = State(initialValue: model)
        // Set up before launching ends, so a click on a notification that opens the app is not lost.
        let notifications = SummaryNotifications()
        _notifications = State(initialValue: notifications)
        model.notifications = notifications
        Task { await model.load() }
    }

    private static var mode: MainModel.Mode {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "sampleFiles") { return .sample }
        #endif
        return .real
    }

    var body: some Scene {
        Window(Text(verbatim: AppInfo.displayName), id: MainWindow.id) {
            MainWindow(model: model)
        }
        .defaultSize(width: 760, height: 680)
        .commands {
            SidebarCommands()
            InspectorCommands()
            RuleCommands(model: model)
            UndoCommands(model: model)
            UpdateCommands(updater: updater)
        }
        Window("Advanced", id: AdvancedWindow.id) {
            AdvancedWindow(model: model)
        }
        .defaultSize(width: 1100, height: 700)
        Settings {
            SettingsView(model: model, loginItem: loginItem, notifications: notifications)
        }
        MenuBarExtra {
            MenuBarView(model: model)
        } label: {
            MenuBarIcon(model: model, delegate: delegate, notifications: notifications)
        }
        .menuBarExtraStyle(.window)
    }
}
