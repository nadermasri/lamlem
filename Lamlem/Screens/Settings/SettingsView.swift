import LamlemCore
import SwiftUI

/// Opening at login, and every folder Lamlem can use with a way to take each one back.
struct SettingsView: View {
    let model: MainModel
    let loginItem: LoginItem
    let notifications: SummaryNotifications

    var body: some View {
        let entries = model.library?.entries ?? []
        Form {
            LoginSection(loginItem: loginItem)
            SummarySection(model: model, notifications: notifications)
            section("Folders Lamlem watches", entries.filter(\.grant.isWatched),
                    empty: "None yet. Add one from the main window.")
            section("Folders files are moved into", entries.filter { !$0.grant.isWatched },
                    empty: "None yet. Lamlem asks when a rule needs one.")
            if !model.learned.choices.isEmpty {
                Section {
                    LabeledContent("Learned from \(model.learned.choices.count) of your choices") {
                        Button("Forget") { model.forgetLearned() }
                    }
                }
            }
            Text("Removing access keeps your rules. They wait until you allow the folder again.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 520)
        .onAppear { loginItem.refresh() }
    }

    private func section(
        _ title: LocalizedStringKey, _ entries: [FolderLibrary.Entry], empty: LocalizedStringKey
    ) -> some View {
        Section(title) {
            if entries.isEmpty {
                Text(empty)
                    .foregroundStyle(.secondary)
            }
            ForEach(entries) { FolderAccessRow(model: model, entry: $0) }
        }
    }
}

private struct LoginSection: View {
    let loginItem: LoginItem

    var body: some View {
        Section {
            Toggle("Open Lamlem at login", isOn: Binding(
                get: { [.on, .needsApproval].contains(loginItem.state) },
                set: { loginItem.set($0) }))
            if loginItem.state == .needsApproval {
                HStack {
                    Text("macOS needs you to allow this in System Settings.")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Open System Settings") { loginItem.openSystemSettings() }
                }
            } else if loginItem.state == .failed {
                Text("macOS did not allow this. Try moving Lamlem to the Applications folder.")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text("Lamlem keeps sorting from the menu bar when its window is closed.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct FolderAccessRow: View {
    let model: MainModel
    let entry: FolderLibrary.Entry

    var body: some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: FileManager.default.displayName(atPath: entry.url.path))
                    Text(verbatim: entry.url.path)
                        .font(TypeStyle.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if entry.access != .ready {
                        Text(entry.access == .missing ? "Not found" : "No access")
                            .font(TypeStyle.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } icon: {
                Image(systemName: entry.access == .ready ? "folder" : "exclamationmark.triangle")
            }
            Spacer()
            if entry.access != .ready {
                Button("Choose again…") { Task { await model.chooseAgain(entry.id) } }
            }
            if entry.grant.bookmark != nil {
                Button("Remove access") { model.removeAccess(entry.id) }
            }
        }
    }
}
