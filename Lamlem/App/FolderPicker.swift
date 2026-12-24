import AppKit
import UniformTypeIdentifiers

/// The system's folder picker. Choosing a folder there is what lets the app use it.
@MainActor
enum FolderPicker {
    private static var isOpening = false
    private static var openPanel: NSOpenPanel?

    /// Opens at most one picker. A second one while the first is open freezes the app for a minute,
    /// which used to happen when clicks piled up while macOS was slow to show it.
    static func choose(startingAt url: URL?, message: String) async -> URL? {
        await chooseFolders(startingAt: url, many: false, message: message).first
    }

    static func chooseSeveral(startingAt url: URL?, message: String) async -> [URL] {
        await chooseFolders(startingAt: url, many: true, message: message)
    }

    private static func chooseFolders(startingAt url: URL?, many: Bool, message: String) async -> [URL] {
        await open { panel in
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.allowsMultipleSelection = many
            panel.directoryURL = url
            panel.message = message
            panel.prompt = String(localized: "Allow")
        }
    }

    static func chooseFiles(_ types: [UTType], many: Bool, message: String) async -> [URL] {
        await open { panel in
            panel.allowedContentTypes = types
            panel.allowsMultipleSelection = many
            panel.message = message
        }
    }

    private static func open(_ setUp: (NSOpenPanel) -> Void) async -> [URL] {
        guard !isOpening else {
            openPanel?.makeKeyAndOrderFront(nil)
            return []
        }
        isOpening = true
        defer {
            isOpening = false
            openPanel = nil
        }
        let panel = NSOpenPanel()
        openPanel = panel
        setUp(panel)
        return await panel.begin() == .OK ? panel.urls : []
    }
}
