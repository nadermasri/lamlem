import Observation
import UserNotifications

/// Sends the weekly summary. Made on this Mac and sent nowhere else.
@MainActor
@Observable
final class SummaryNotifications: NSObject, UNUserNotificationCenterDelegate {
    private nonisolated static let folderKey = "folder"
    private nonisolated static let category = "weeklySummary"
    private nonisolated static let cleanUp = "cleanUp"

    /// Called with a folder's id when the user wants to clean it up. Clicks before this is set are kept.
    @ObservationIgnored var onOpen: ((String?) -> Void)? {
        didSet {
            guard let onOpen, let early else { return }
            self.early = nil
            onOpen(early.folderID)
        }
    }

    private(set) var isDenied = false
    @ObservationIgnored private var early: (folderID: String?, Void)?
    private var center: UNUserNotificationCenter { .current() }

    override init() {
        super.init()
        center.delegate = self
        let action = UNNotificationAction(
            identifier: Self.cleanUp, title: String(localized: "Clean up…"), options: .foreground)
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.category, actions: [action], intentIdentifiers: [])
        ])
    }

    /// macOS asks the user the first time.
    func requestPermission() async -> Bool {
        let isAllowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        isDenied = !isAllowed
        return isAllowed
    }

    func refresh() async {
        isDenied = await center.notificationSettings().authorizationStatus == .denied
    }

    func send(sorted: Int, waiting: (files: Int, folder: String, id: String)?) async {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your week in Lamlem")
        var lines: [String] = []
        if sorted > 0 { lines.append(String(localized: "\(sorted) files tucked away.")) }
        if let waiting {
            lines.append(String(localized: "\(waiting.files) files in “\(waiting.folder)” are ready to sort."))
            content.categoryIdentifier = Self.category
            content.userInfo = [Self.folderKey: waiting.id]
        }
        content.body = lines.joined(separator: " ")
        try? await center.add(UNNotificationRequest(identifier: Self.category, content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let folderID = response.notification.request.content.userInfo[Self.folderKey] as? String
        Task { @MainActor in self.open(folderID) }
        completionHandler()
    }

    /// Shows the summary even while Lamlem is in front.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }

    private func open(_ folderID: String?) {
        if let onOpen { onOpen(folderID) } else { early = (folderID, ()) }
    }
}
