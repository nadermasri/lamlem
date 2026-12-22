import LamlemCore
import SwiftUI

/// Every folder Lamlem can use, with a way to take each one back.
struct SettingsView: View {
    let model: MainModel

    var body: some View {
        let entries = model.library?.entries ?? []
        Form {
            section("Folders Lamlem watches", entries.filter(\.grant.isWatched),
                    empty: "None yet. Add one from the main window.")
            section("Folders files are moved into", entries.filter { !$0.grant.isWatched },
                    empty: "None yet. Lamlem asks when a rule needs one.")
            Text("Removing access keeps your rules. They wait until you allow the folder again.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 420)
        .task { await model.load() }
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
