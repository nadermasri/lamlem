import LamlemCore
import SwiftUI

struct RunHeader: View {
    let run: ActivityRun
    let canUndo: Bool
    let undo: () async -> Void

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Text(run.date, format: .dateTime.hour().minute())
                .font(TypeStyle.sectionHeader)
            Text("\(run.records.count) changes")
                .font(TypeStyle.secondary)
                .foregroundStyle(.secondary)
            Spacer()
            if canUndo {
                Button("Undo this run") { Task { await undo() } }
                    .controlSize(.small)
            }
        }
        .padding(.top, Spacing.xs)
        .listRowSeparator(.hidden, edges: .top)
    }
}
