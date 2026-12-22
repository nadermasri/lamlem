import LamlemCore
import SwiftUI

/// Asks how the user organizes their own folders, shows what Lamlem understood, and lets them correct it.
struct FilingSetup: View {
    let model: MainModel
    let folder: WatchedFolder

    @Environment(\.dismiss) private var dismiss
    @State private var system: FilingSystem?
    @State private var tree: FolderTree?
    @State private var isScanning = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("How do you organize your files?")
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Show Lamlem the folder you keep them in. New files in “\(folder.name)” then go to the right place inside it.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Spacing.l)
            Divider()
            if let system, let tree {
                form(system, tree)
            } else {
                start
            }
            Divider()
            footer
                .padding(Spacing.m)
        }
        .frame(width: 640, height: 600)
        .task {
            guard let saved = model.filingRule(in: folder.id)?.filingSystem else { return }
            tree = await MainModel.scan(saved.root)
            system = saved
        }
    }

    private var start: some View {
        VStack(spacing: Spacing.m) {
            FilingExample()
            Button("Choose your main folder…") { choose() }
                .buttonStyle(.borderedProminent)
                .disabled(isScanning)
            Text("For example, the folder that holds your semesters or projects. Lamlem only reads folder names.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func form(_ system: FilingSystem, _ tree: FolderTree) -> some View {
        Form {
            Section {
                LabeledContent("Main folder") {
                    Text(verbatim: Destination.path(of: system.root, in: model.base))
                    Button("Change…") { choose() }
                }
            }
            Section("What is in it") {
                if system.levels.isEmpty {
                    Text("There are no folders in it yet. Choose a folder that already has some.")
                }
                ForEach(system.levels.indices, id: \.self) { depth in
                    LevelRow(names: tree.names(at: depth), level: Binding(
                        get: { self.system?.levels[depth] ?? .other },
                        set: { change(depth, to: $0) }))
                }
                let periods = system.periods(in: tree)
                if !periods.isEmpty {
                    Picker("Put new files in", selection: Binding(
                        get: { self.system?.currentPeriod ?? "" }, set: { self.system?.currentPeriod = $0.isEmpty ? nil : $0 })) {
                        ForEach(periods, id: \.self) { Text(verbatim: $0).tag($0) }
                        Divider()
                        Text("Any of them").tag("")
                    }
                }
            }
            if system.isComplete {
                Section {
                    PlanList(model: model, rules: [model.rule(filingInto: system, in: folder.id)], folderID: folder.id)
                } header: {
                    Text("Files that fit now")
                } footer: {
                    Text("Lamlem looks for a course code or name in the file’s name and, for PDFs, in its text. If it is not sure, the file stays and you choose.")
                        .font(TypeStyle.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Mark one level as Course or project, so Lamlem knows what to look for in your files.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Use these folders") {
                guard let system else { return }
                if model.savePlacing(model.rule(filingInto: system, in: folder.id), in: folder.id) { dismiss() }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(system?.isComplete != true)
        }
    }

    /// Each meaning is used once, so the level that had it before gives it up.
    private func change(_ depth: Int, to level: FilingSystem.Level) {
        guard var changed = system else { return }
        if level != .other {
            for index in changed.levels.indices where changed.levels[index] == level { changed.levels[index] = .other }
        }
        changed.levels[depth] = level
        changed.currentPeriod = tree.flatMap { FilingSystem.newest(of: changed.periods(in: $0)) }
        system = changed
    }

    private func choose() {
        Task {
            guard let root = await model.chooseDestination() else { return }
            isScanning = true
            let found = await MainModel.scan(root)
            tree = found
            system = .guess(root: root, tree: found)
            isScanning = false
        }
    }
}

private struct LevelRow: View {
    let names: [String]
    @Binding var level: FilingSystem.Level

    var body: some View {
        Picker(selection: $level) {
            Text("Semester or year").tag(FilingSystem.Level.period)
            Text("Course or project").tag(FilingSystem.Level.subject)
            Text("Kind of file").tag(FilingSystem.Level.type)
            Text("Something else").tag(FilingSystem.Level.other)
        } label: {
            Text(verbatim: names.prefix(4).formatted(.list(type: .and, width: .narrow)) + (names.count > 4 ? "…" : ""))
                .lineLimit(2)
        }
    }
}

private struct FilingExample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            row("School", depth: 0)
            row("Fall semester", depth: 1)
            row("CS 201", depth: 2)
            row("Lectures", depth: 3)
            row("Sample exams", depth: 3)
            row("Assignments", depth: 3)
        }
        .padding(Spacing.m)
        .background(Palette.cardFill, in: RoundedRectangle(cornerRadius: Radius.medium))
        .accessibilityElement(children: .combine)
    }

    private func row(_ name: LocalizedStringKey, depth: Int) -> some View {
        Label(name, systemImage: "folder")
            .padding(.leading, CGFloat(depth) * Spacing.l)
    }
}
