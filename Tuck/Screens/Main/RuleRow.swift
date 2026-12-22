import SwiftUI

struct RuleRow: View {
    let rule: SampleRule
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: rule.symbol)
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: Spacing.l)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(rule.name)
                    .font(TypeStyle.rowTitle)
                Text(rule.summary)
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Text("\(rule.filesThisWeek) this week")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Toggle(rule.name, isOn: $isOn)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
        }
        .padding(.vertical, Spacing.xs)
    }
}
