import LamlemCore
import SwiftUI

struct ReviewCard: View {
    let item: Review.Item
    let isSelected: Bool
    let base: URL
    let toggle: () -> Void
    let quickLook: () -> Void
    let accept: () -> Void

    var body: some View {
        Button(action: toggle) {
            VStack(spacing: Spacing.xs) {
                FileThumbnail(url: item.url, size: 120)
                    .padding(.top, Spacing.xs)
                Text(verbatim: item.url.lastPathComponent)
                    .font(TypeStyle.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .truncationMode(.middle)
                    .multilineTextAlignment(.center)
                outcome
                    .font(TypeStyle.caption)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.center)
            }
            .padding(Spacing.xs)
            .frame(maxWidth: .infinity)
            .background(isSelected ? Palette.accent.opacity(0.18) : Palette.cardFill,
                        in: RoundedRectangle(cornerRadius: Radius.medium))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.medium)
                    .strokeBorder(isSelected ? Palette.accent : Palette.separator, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .overlay(alignment: .topTrailing) {
            Button("Quick Look", systemImage: "eye", action: quickLook)
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Quick Look")
                .padding(Spacing.xs)
        }
        .overlay(alignment: .bottom) {
            if let suggestion = item.suggestion {
                Button("Accept", action: accept)
                    .controlSize(.mini)
                    .help(Destination.path(of: suggestion.folder, in: base))
                    .padding(.bottom, Spacing.xxs)
            }
        }
    }

    @ViewBuilder
    private var outcome: some View {
        if item.isLeft {
            Text("Stays here").foregroundStyle(.secondary)
        } else if let plan = item.choice ?? item.plan {
            switch plan.outcome {
            case .planned(_, let steps) where !steps.isEmpty:
                VStack(spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                        Text(step.shortPhrase(base: base).startingUppercase)
                            .lineLimit(steps.count > 1 ? 1 : 2, reservesSpace: true)
                            .truncationMode(.middle)
                    }
                }
                .foregroundStyle(item.goesToTrash ? AnyShapeStyle(.red) : AnyShapeStyle(.tint))
                .help(steps.map { $0.phrase(base: base) }.formatted(.list(type: .and)).startingUppercase)
            case .held(_, let reason) where item.suggestion != nil:
                Text(reason.note)
                    .foregroundStyle(Palette.suggestion)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .held(_, let reason): Text(reason.note).foregroundStyle(item.isAsking ? Palette.suggestion : .orange).help(reason.note)
            default: Text("Stays here").foregroundStyle(.secondary)
            }
        } else {
            Text("Checking…").foregroundStyle(.secondary)
        }
    }
}
