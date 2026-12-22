import LamlemCore
import SwiftUI

struct RuleRow: View {
    let rule: Rule
    let summary: String
    let filesThisWeek: Int
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: rule.conditions.first?.symbol ?? "doc")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: Spacing.l)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: rule.name)
                    .font(TypeStyle.rowTitle)
                Text(verbatim: summary)
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Text("\(filesThisWeek) this week")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Toggle(isOn: $isOn) { Text(verbatim: rule.name) }
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
        }
        .padding(.vertical, Spacing.xs)
    }
}
