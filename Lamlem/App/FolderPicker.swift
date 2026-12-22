import AppKit

/// The system's folder picker. Choosing a folder there is what lets the app use it.
@MainActor
enum FolderPicker {
    private static var isOpening = false
    private static var openPanel: NSOpenPanel?

    /// Opens at most one picker. A second one while the first is open freezes the app for a minute,
    /// which used to happen when clicks piled up while macOS was slow to show it.
    static func choose(startingAt url: URL?, message: String) async -> URL? {
        guard !isOpening else {
            openPanel?.makeKeyAndOrderFront(nil)
            return nil
        }
        isOpening = true
        defer {
            isOpening = false
            openPanel = nil
        }
        let panel = NSOpenPanel()
        openPanel = panel
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = url
        panel.message = message
        panel.prompt = String(localized: "Allow")
        return await panel.begin() == .OK ? panel.url : nil
    }
}
