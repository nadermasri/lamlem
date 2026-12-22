import LamlemCore
import SwiftUI

/// What was sorted today, a pause button and the latest changes, one click away.
struct MenuBarView: View {
    let model: MainModel

    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("\(model.filesToday) files tucked away today")
                    .font(TypeStyle.rowTitle)
                    .accessibilityAddTraits(.isHeader)
                status
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
            }
            PauseControl(model: model)
            Divider()
            latest
            Divider()
            HStack {
                Button("Open Lamlem") { show { openWindow(id: MainWindow.id) } }
                    .keyboardShortcut("o")
                Spacer()
                Button("Settings", systemImage: "gearshape") { show { openSettings() } }
                    .labelStyle(.iconOnly)
                    .help("Settings")
                Button("Quit Lamlem", systemImage: "power") { NSApp.terminate(nil) }
                    .labelStyle(.iconOnly)
                    .help("Quit Lamlem")
            }
        }
        .padding(Spacing.m)
        .frame(width: 320)
    }

    @ViewBuilder
    private var status: some View {
        let ready = model.folders.count { $0.access == .ready }
        if model.folders.isEmpty {
            Text("No folders yet")
        } else if ready < model.folders.count {
            Text("Some folders need your attention")
        } else {
            Text("Watching \(ready) folders")
        }
    }

    @ViewBuilder
    private var latest: some View {
        let records = model.activity.latest(3)
        if records.isEmpty {
            Text("Sorted files will appear here.")
                .font(TypeStyle.secondary)
                .foregroundStyle(.secondary)
        }
        ForEach(records) { record in
            MenuBarRow(record: record, problem: model.activity.problems[record.id]) {
                await model.activity.undo(change: record.id)
            }
        }
        .disabled(model.activity.isBusy)
    }

    /// The app has no Dock icon at this point, so it has to be brought forward.
    private func show(_ open: () -> Void) {
        NSApp.setActivationPolicy(.regular)
        open()
        NSApp.activate()
    }
}

private struct MenuBarRow: View {
    let record: ActionRecord
    let problem: UndoProblem?
    let undo: () async -> Void

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: record.symbol)
                .foregroundStyle(.secondary)
                .frame(width: Spacing.l)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: record.source.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(problem.map(record.note) ?? record.summary)
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if problem == nil {
                Button("Undo") { Task { await undo() } }
                    .controlSize(.small)
                    .accessibilityHint(Text(verbatim: record.source.lastPathComponent))
            }
        }
    }
}
