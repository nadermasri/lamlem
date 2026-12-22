import LamlemCore
import SwiftUI

struct ActionRow: View {
    @Binding var action: LamlemCore.Action
    let base: URL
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
        case .move(let url): FolderField(label: "Move to folder", url: url, base: base) { action = .move(to: $0) }
        case .copy(let url): FolderField(label: "Copy to folder", url: url, base: base) { action = .copy(to: $0) }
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
        }
    }
}

/// Keeps what was typed, since a path loses its last slash once it becomes a URL.
private struct FolderField: View {
    let label: LocalizedStringKey
    let base: URL
    let onChange: (URL) -> Void

    @State private var text: String

    init(label: LocalizedStringKey, url: URL, base: URL, onChange: @escaping (URL) -> Void) {
        self.label = label
        self.base = base
        self.onChange = onChange
        _text = State(initialValue: Destination.path(of: url, in: base))
    }

    var body: some View {
        TextField(label, text: $text, prompt: Text(verbatim: "Documents/Invoices"))
            .onChange(of: text) { onChange(Destination.url(for: text, in: base) ?? base) }
    }
}
