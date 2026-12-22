import LamlemCore
import LamlemIntelligence
import SwiftUI

/// Chooses the folders Lamlem may pick from when it looks inside files.
struct SmartSetup: View {
    let model: MainModel
    let folder: WatchedFolder

    @Environment(\.dismiss) private var dismiss
    @State private var options: [URL] = []
    @State private var chosen: Set<URL> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Label("Smart sorting", systemImage: "sparkles")
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Lamlem looks inside each new file in “\(folder.name)” and picks the folder that fits. Files never leave your Mac.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Spacing.l)
            Divider()
            Form {
                if !model.canSortByContent {
                    Label("This needs macOS 26 or newer with Apple Intelligence turned on. Until then, your other rules do the sorting.",
                          systemImage: "exclamationmark.triangle")
                }
                folders
                Section {
                    Label("If it is sure, the file moves. You can undo it.", systemImage: "checkmark.circle")
                    Label("If it is not sure, the file stays and Sort now asks you.", systemImage: "questionmark.circle")
                    Label("New folders are only made after you agree.", systemImage: "folder.badge.plus")
                } header: {
                    Text("What happens")
                } footer: {
                    Text("It can be wrong. Rules for exact things, such as invoices, still go first.")
                        .font(TypeStyle.caption)
                        .foregroundStyle(.secondary)
                }
                if !model.learned.choices.isEmpty {
                    Section {
                        LabeledContent("Learned from \(model.learned.choices.count) of your choices") {
                            Button("Forget") { model.forgetLearned() }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            Divider()
            footer
                .padding(Spacing.m)
        }
        .frame(width: 560, height: 600)
        .onAppear {
            options = model.smartFolderOptions(for: folder)
            chosen = Set(model.smartRule(in: folder.id)?.smartSorting?.roots ?? options)
        }
    }

    private var folders: some View {
        Section {
            ForEach(options, id: \.self) { url in
                Toggle(isOn: Binding(get: { chosen.contains(url) }, set: { isOn in
                    if isOn { chosen.insert(url) } else { chosen.remove(url) }
                })) {
                    Label { Text(verbatim: Destination.path(of: url, in: model.base)) } icon: { Image(systemName: "folder") }
                }
            }
            Button("Add a folder…") {
                Task {
                    guard let url = await model.chooseDestination() else { return }
                    if !options.contains(url) { options.append(url) }
                    chosen.insert(url)
                }
            }
        } header: {
            Text("Folders it can choose from")
        } footer: {
            Text("It also uses the folders inside them.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Turn on") {
                let rule = model.rule(choosingIn: options.filter(chosen.contains), for: folder.id)
                if model.savePlacing(rule, in: folder.id) { dismiss() }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(chosen.isEmpty)
        }
    }
}
