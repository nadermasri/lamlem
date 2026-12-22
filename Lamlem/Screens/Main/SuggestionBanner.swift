import SwiftUI

struct SuggestionBanner: View {
    let message: LocalizedStringKey
    var action: LocalizedStringKey = "Create rule"
    let create: () -> Void
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: "lightbulb")
                .font(.title3)
                .foregroundStyle(Palette.suggestion)
                .accessibilityHidden(true)
            Text(message)
                .font(TypeStyle.body)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action, action: create)
                .buttonStyle(.borderedProminent)
                .tint(Palette.suggestion)
            Button("Dismiss suggestion", systemImage: "xmark", action: dismiss)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help("Lamlem won’t suggest this again for this folder.")
        }
        .padding(Spacing.s)
        .background(Palette.suggestionFill, in: RoundedRectangle(cornerRadius: Radius.medium))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.medium)
                .strokeBorder(Palette.suggestion.opacity(0.35))
        }
        .accessibilityElement(children: .contain)
    }
}
