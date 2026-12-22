import LamlemCore
import SwiftUI

struct ActivityRow: View {
    let record: ActionRecord
    let problem: UndoProblem?
    let undo: () async -> Void
    let allow: (URL) async -> Void

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: record.symbol)
                .foregroundStyle(.secondary)
                .frame(width: Spacing.l)
                .accessibilityHidden(true)
            PreviewThumbnail(url: record.currentURL)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: record.source.lastPathComponent)
                    .font(TypeStyle.body)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(record.summary)
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
                Text(verbatim: record.ruleName)
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            trailing
        }
        .padding(.vertical, Spacing.xxs)
    }

    @ViewBuilder
    private var trailing: some View {
        if case .folderNotAllowed(let folder) = problem {
            VStack(alignment: .trailing, spacing: Spacing.xxs) {
                Text(record.note(for: .folderNotAllowed(folder)))
                    .font(TypeStyle.caption)
                    .foregroundStyle(.secondary)
                Button("Allow…") { Task { await allow(folder) } }
                    .controlSize(.small)
            }
        } else if let problem {
            Text(record.note(for: problem))
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 200, alignment: .trailing)
        } else {
            Button("Undo") { Task { await undo() } }
                .controlSize(.small)
                .accessibilityHint(Text(verbatim: record.source.lastPathComponent))
        }
    }
}
