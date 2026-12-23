import LamlemCore
import SwiftUI

/// The whole app for most people: one folder, a few groups, and a button for each.
struct MainWindow: View {
    static let id = "main"

    @Bindable var model: MainModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Text(verbatim: AppInfo.displayName))
                .navigationDestination(isPresented: $model.isShowingHistory) {
                    ActivityView(model: model.activity, undoableOnly: false)
                        .navigationTitle("History")
                }
                .toolbar {
                    Button("History", systemImage: "clock") { model.isShowingHistory = true }
                        .help("See and undo everything Lamlem did")
                    Button("Folders", systemImage: "folder") { model.isChoosingPlaces = true }
                        .help("Choose what to clean up and where your things live")
                    Button("Advanced", systemImage: "slider.horizontal.3") { openWindow(id: AdvancedWindow.id) }
                        .help("Rules, starter packs and other details")
                }
        }
        .frame(minWidth: 620, minHeight: 480)
        .task { await model.load() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshFolders()
        }
        .sheet(isPresented: $model.isChoosingPlaces) { SetupView(model: model, isWelcome: false) }
        .sheet(isPresented: $model.isShowingWelcome) { SetupView(model: model, isWelcome: true) }
        .modifier(ProblemAlert(model: model, isActive: !model.isAdvancedOpen))
    }

    @ViewBuilder
    private var content: some View {
        if let folder = model.cleaningFolder {
            CleanUpView(model: model, folder: folder, tidy: model.tidy(for: folder.id))
                .id(folder.id)
        } else if !model.isLoading {
            NoFoldersView(model: model)
        } else {
            ProgressView()
        }
    }
}
