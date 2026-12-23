import LamlemCore
import SwiftUI

/// Two questions: what gets messy, and where things belong. Everything else follows from that.
struct SetupView: View {
    let model: MainModel
    let isWelcome: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var isAdding = false

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(Spacing.l)
            Divider()
            Form {
                Section("Which folder gets messy?") {
                    ForEach(model.folders) { folder in
                        row(folder.name, symbol: folder.symbol) { chosen }
                    }
                    ForEach(["Downloads", "Desktop"], id: \.self) { name in
                        let url = model.base.appending(path: name, directoryHint: .isDirectory)
                        if !model.isWatching(url) {
                            row(FileManager.default.displayName(atPath: url.path), symbol: "folder") {
                                Button("Choose…") { add { await model.addFolder(startingAt: url) } }
                            }
                        }
                    }
                }
                Section {
                    ForEach(model.places, id: \.self) { url in
                        row(Destination.path(of: url, in: model.base), symbol: "folder.fill") {
                            Button("Remove", systemImage: "minus.circle") { add { await model.removePlace(url) } }
                                .labelStyle(.iconOnly)
                                .buttonStyle(.borderless)
                                .help("Stop using this folder. Its files stay where they are.")
                        }
                    }
                    ForEach(suggested, id: \.self) { url in
                        row(FileManager.default.displayName(atPath: url.path), symbol: "folder") {
                            Button("Choose…") { add { await model.addPlace(startingAt: url) } }
                        }
                    }
                    if model.library != nil {
                        Button("Another folder…") { add { await model.addPlace(startingAt: nil) } }
                    }
                } header: {
                    Text("Where do your things live?")
                } footer: {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text("Choose the main folders, such as School or Documents. Lamlem also uses the folders inside them.")
                        if !model.canSortByContent {
                            Text("Looking inside files needs macOS 26 or newer with Apple Intelligence turned on. Without it, Lamlem goes by names and asks you more often.")
                        }
                    }
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .disabled(model.folders.isEmpty)
            }
            .formStyle(.grouped)
            .disabled(isAdding)
            Divider()
            footer
                .padding(Spacing.m)
        }
        .frame(width: 560, height: 620)
        .onDisappear { if isWelcome { model.finishWelcome() } }
    }

    private var header: some View {
        VStack(spacing: Spacing.xs) {
            if isWelcome {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
            }
            Text(isWelcome ? "Welcome to Lamlem" : "Your folders")
                .font(TypeStyle.title)
                .accessibilityAddTraits(.isHeader)
            Text("Answer two questions, and Lamlem shows you how it would tidy up. Nothing moves until you say so, and your files never leave your Mac.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        HStack {
            if isWelcome, model.folders.isEmpty { Button("Skip") { dismiss() } }
            Spacer()
            Button(isWelcome ? "Show me" : "Done") { dismiss() }
                .keyboardShortcut(.defaultAction)
                .disabled(isWelcome && model.folders.isEmpty)
        }
    }

    private var chosen: some View {
        Image(systemName: "checkmark.circle.fill")
            .foregroundStyle(Palette.accent)
            .accessibilityLabel("Chosen")
    }

    /// Folders most people have, until they are chosen.
    private var suggested: [URL] {
        let names = model.library == nil ? ["School", "Documents", "Pictures"] : ["Documents", "Pictures"]
        let taken = Set((model.places + model.folders.map(\.url)).map(\.standardizedFileURL.path))
        return names.map { model.base.appending(path: $0, directoryHint: .isDirectory) }
            .filter { !taken.contains($0.standardizedFileURL.path) }
    }

    private func row(_ name: String, symbol: String, @ViewBuilder trailing: () -> some View) -> some View {
        HStack {
            Label { Text(verbatim: name) } icon: { Image(systemName: symbol) }
            Spacer()
            trailing()
        }
    }

    private func add(_ work: @escaping () async -> Void) {
        isAdding = true
        Task {
            await work()
            isAdding = false
        }
    }
}
