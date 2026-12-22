import SwiftUI

struct SummarySection: View {
    let model: MainModel
    let notifications: SummaryNotifications

    var body: some View {
        Section {
            Toggle("Weekly summary", isOn: Binding(get: { model.wantsWeeklySummary }, set: set))
            if notifications.isDenied {
                Text("Notifications are off for Lamlem. You can allow them in System Settings, under Notifications.")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text("A notification on Mondays with what was sorted and what is ready to clean up.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
        .task { if model.wantsWeeklySummary { await notifications.refresh() } }
    }

    private func set(_ isOn: Bool) {
        guard isOn else { return model.setWeeklySummary(false) }
        Task { if await notifications.requestPermission() { model.setWeeklySummary(true) } }
    }
}
