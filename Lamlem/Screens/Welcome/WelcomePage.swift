import SwiftUI

struct WelcomePage<Icon: View, Content: View>: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    @ViewBuilder let icon: Icon
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: Spacing.l) {
            icon
                .accessibilityHidden(true)
            VStack(spacing: Spacing.xxs) {
                Text(title)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: Spacing.m) {
                content
            }
            .frame(width: 440)
        }
        .padding(Spacing.l)
    }
}

struct WelcomeSymbol: View {
    let name: String

    var body: some View {
        Image(systemName: name)
            .font(.system(size: 52))
            .foregroundStyle(Palette.accent)
            .frame(height: 72)
    }
}

struct WelcomePoint: View {
    let symbol: String
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(Palette.accent)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(title)
                    .font(TypeStyle.rowTitle)
                Text(text)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
