import SwiftUI

struct CleanUpHeader: View {
    let model: MainModel
    let folder: WatchedFolder
    let tidy: Tidy
    let groups: [Tidy.Group]

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                name
                HStack(spacing: Spacing.xs) {
                    if tidy.isChecking, folder.access == .ready { ProgressView().controlSize(.mini) }
                    Text(status)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            Spacer()
            if !groups.isEmpty {
                Button("Accept all") { Task { await tidy.acceptAll(model: model) } }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.return, modifiers: .command)
                    .help("Accept every group. You can undo each one afterwards.")
            }
        }
    }

    @ViewBuilder
    private var name: some View {
        if model.folders.count > 1 {
            Menu {
                Picker("Folder", selection: Binding(get: { folder.id }, set: { model.cleaningID = $0 })) {
                    ForEach(model.folders) { Text(verbatim: $0.name).tag($0.id) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                Text(verbatim: folder.name).font(TypeStyle.title)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        } else {
            Text(verbatim: folder.name)
                .font(TypeStyle.title)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var status: String {
        if folder.access != .ready { return "" }
        if tidy.isChecking { return String(localized: "Looked at \(tidy.checkedCount) of \(tidy.items.count)") }
        let ready = groups.reduce(0) { $0 + $1.items.count }
        let unsure = tidy.questions.count
        var parts: [String] = []
        if ready > 0 { parts.append(String(localized: "\(ready) files ready to tidy")) }
        if unsure > 0 { parts.append(String(localized: "\(unsure) questions for you")) }
        return parts.isEmpty ? String(localized: "Nothing to do here") : parts.formatted(.list(type: .and, width: .narrow))
    }
}
