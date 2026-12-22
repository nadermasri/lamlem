import SwiftUI

@main
struct TuckApp: App {
    @State private var model = MainModel()

    var body: some Scene {
        WindowGroup {
            MainWindow(model: model)
        }
        .defaultSize(width: 1100, height: 700)
        .commands {
            SidebarCommands()
            InspectorCommands()
        }
    }
}
