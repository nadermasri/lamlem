import LamlemCore
import SwiftUI

/// What was just accepted, each with its own Undo.
struct DoneList: View {
    let model: MainModel
    let tidy: Tidy

    var body: some View {
        let undoable = Set(model.activity.records.filter { model.activity.problems[$0.id] == nil }.map(\.runID))
        let done = tidy.done.filter { undoable.contains($0.id) || $0.count == 0 && $0.failures > 0 }
        if !done.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack {
                    Text("Done")
                        .font(TypeStyle.sectionHeader)
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    let runs = done.filter { $0.count > 0 }.map(\.id)
                    if runs.count > 1 {
                        Button("Undo all") { Task { await model.activity.undo(runs: runs) } }
                            .controlSize(.small)
                            .help("Take back everything accepted since you opened Lamlem")
                    }
                }
                ForEach(done.prefix(5)) { group in
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: group.count > 0 ? "checkmark.circle.fill" : "exclamationmark.triangle")
                            .foregroundStyle(group.count > 0 ? AnyShapeStyle(.green) : AnyShapeStyle(.orange))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 0) {
                            if group.count > 0 { Text(verbatim: group.kind.title(count: group.count)) }
                            if group.failures > 0 {
                                Text("\(group.failures) files could not be moved and are still here.")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if group.count > 0 {
                            Button("Undo") { Task { await model.activity.undo(run: group.id) } }
                                .controlSize(.small)
                                .accessibilityHint(Text(verbatim: group.kind.title(count: group.count)))
                        }
                    }
                }
            }
            .disabled(model.activity.isBusy)
        }
    }
}
