import SwiftUI

/// Always on screen, so it is also where the app gets hold of SwiftUI's way to open windows.
struct MenuBarIcon: View {
    let model: MainModel
    let delegate: AppDelegate
    let notifications: SummaryNotifications

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: model.isPaused ? "pause.circle" : "tray.and.arrow.down")
            .accessibilityLabel(Text(verbatim: AppInfo.displayName))
            .onAppear {
                delegate.useMainWindow { openWindow(id: MainWindow.id) }
                notifications.onOpen = { folderID in
                    delegate.showMainWindow()
                    if let folderID { model.cleanUp(folderID) }
                }
            }
    }
}
