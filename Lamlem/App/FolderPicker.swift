import AppKit

/// The system's folder picker. Choosing a folder there is what lets the app use it.
@MainActor
enum FolderPicker {
    static func choose(startingAt url: URL?, message: String) async -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = url
        panel.message = message
        panel.prompt = String(localized: "Allow")
        return await panel.begin() == .OK ? panel.url : nil
    }
}
