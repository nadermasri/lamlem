import SwiftUI

struct ActivityHeader: View {
    @Bindable var model: ActivityModel
    let undoableOnly: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(undoableOnly ? "Undo" : "Activity")
                .font(TypeStyle.title)
                .accessibilityAddTraits(.isHeader)
            Text("\(model.reversible.count) changes can be undone")
                .font(TypeStyle.secondary)
                .foregroundStyle(.secondary)
            if model.isSample {
                Label("Sample files. Undo works on them, not on your own files.", systemImage: "info.circle")
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
            }
            if let notice = model.notice {
                HStack {
                    Label(text(for: notice), systemImage: "exclamationmark.triangle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Dismiss", systemImage: "xmark") { model.notice = nil }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                }
                .padding(Spacing.s)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: Radius.medium))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
    }

    private func text(for notice: ActivityModel.Notice) -> LocalizedStringKey {
        switch notice {
        case .someNotUndone: "Some changes could not be undone. Activity shows why."
        case .logUnavailable: "The activity log could not be used, so nothing was changed."
        }
    }
}
