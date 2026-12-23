import LamlemCore
import SwiftUI

struct ActionRow: View {
    @Binding var action: LamlemCore.Action
    let model: MainModel
    let remove: () -> Void

    var body: some View {
        HStack {
            field
                .frame(maxWidth: .infinity, alignment: .leading)
            RemoveButton(action: remove)
        }
    }

    @ViewBuilder
    private var field: some View {
        switch action {
        case .move(let url): FolderField(label: "Move to folder", url: url, model: model) { action = .move(to: $0) }
        case .copy(let url): FolderField(label: "Copy to folder", url: url, model: model) { action = .copy(to: $0) }
        case .rename(let template):
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                TextField("Rename to", text: Binding(get: { template }, set: { action = .rename(template: $0) }))
                Text(verbatim: "{date}  {name}  {vendor}  {counter}")
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        case .addTags(let tags):
            ListField(label: "Add tags", prompt: "Work, 2026",
                      list: Binding(get: { tags }, set: { action = .addTags($0) }))
        case .moveToTrash: Text("Move to Trash")
        case .sortByContent(let sorting):
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: LamlemCore.Action.sortByContent(sorting).phrase(base: model.base).startingUppercase)
                Text("Change this with Smart sorting in the toolbar.")
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
            }
        case .sortByPerson(let sorting):
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: LamlemCore.Action.sortByPerson(sorting).phrase(base: model.base).startingUppercase)
                Text("Change this with People in the toolbar.")
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
            }
        case .file(let system):
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("File into my folders in \(Destination.path(of: system.root, in: model.base))")
                Text("Change this with My folders in the toolbar.")
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Keeps what was typed, since a path loses its last slash once it becomes a URL.
private struct FolderField: View {
    let label: LocalizedStringKey
    let model: MainModel
    let onChange: (URL) -> Void

    @State private var text: String

    init(label: LocalizedStringKey, url: URL, model: MainModel, onChange: @escaping (URL) -> Void) {
        self.label = label
        self.model = model
        self.onChange = onChange
        _text = State(initialValue: Destination.path(of: url, in: model.base))
    }

    var body: some View {
        HStack {
            TextField(label, text: $text, prompt: Text(verbatim: "Documents/Invoices"))
                .onChange(of: text) { onChange(Destination.url(for: text, in: model.base) ?? model.base) }
            if model.library != nil {
                Button("Choose…") {
                    Task {
                        guard let url = await model.chooseDestination() else { return }
                        text = Destination.path(of: url, in: model.base)
                    }
                }
            }
        }
    }
}
