import AppKit

/// Keeps the app sorting from the menu bar after its windows are closed.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var observers: [any NSObjectProtocol] = []
    private var openMainWindow: (() -> Void)?
    private var shouldShowWindow = false

    func useMainWindow(_ open: @escaping () -> Void) {
        openMainWindow = open
        showWindowIfNeeded()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = NotificationCenter.default
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.willCloseNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { _ in
                // A closing window still counts as visible until the next turn.
                Task { @MainActor in Self.updateDockIcon() }
            })
        }
        if wasOpenedAtLogin {
            for window in NSApp.windows where Self.isAppWindow(window) { window.close() }
            Self.updateDockIcon()
        } else {
            shouldShowWindow = true
            showWindowIfNeeded()
        }
    }

    /// Opening the app again brings its window back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard !hasVisibleWindows else { return true }
        shouldShowWindow = true
        showWindowIfNeeded()
        return false
    }

    func showMainWindow() {
        shouldShowWindow = true
        showWindowIfNeeded()
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// macOS does not reopen a window that was closed before the app last quit.
    private func showWindowIfNeeded() {
        guard shouldShowWindow, let openMainWindow else { return }
        shouldShowWindow = false
        guard !Self.hasWindow else { return }
        NSApp.setActivationPolicy(.regular)
        openMainWindow()
        NSApp.activate()
    }

    private static var hasWindow: Bool {
        NSApp.windows.contains { isAppWindow($0) && ($0.isVisible || $0.isMiniaturized) }
    }

    /// The Dock icon is there only while a window is.
    private static func updateDockIcon() {
        let policy: NSApplication.ActivationPolicy = hasWindow || NSApp.isHidden ? .regular : .accessory
        if NSApp.activationPolicy() != policy { NSApp.setActivationPolicy(policy) }
    }

    /// Leaves out the menu bar popover and other panels.
    private static func isAppWindow(_ window: NSWindow) -> Bool {
        window.styleMask.contains(.titled) && !(window is NSPanel)
    }

    private var wasOpenedAtLogin: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent, event.eventID == kAEOpenApplication
        else { return false }
        return event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
