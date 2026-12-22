import LamlemCore
import SwiftUI

struct ActivityView: View {
    let model: ActivityModel
    let undoableOnly: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let days = model.days(undoableOnly: undoableOnly)
        VStack(spacing: 0) {
            ActivityHeader(model: model, undoableOnly: undoableOnly)
            if days.isEmpty {
                emptyState.frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(days) { day in
                        Section {
                            ForEach(day.runs) { run in
                                RunHeader(run: run, canUndo: canUndo(run)) { await model.undo(run: run.id) }
                                ForEach(run.records) { record in
                                    ActivityRow(record: record, problem: model.problems[record.id]) {
                                        await model.undo(change: record.id)
                                    } allow: {
                                        await model.allow($0)
                                    }
                                }
                            }
                        } header: {
                            DayTitle(date: day.date)
                        }
                    }
                }
                .listStyle(.inset)
                .disabled(model.isBusy)
            }
        }
        .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: model.records)
    }

    private func canUndo(_ run: ActivityRun) -> Bool {
        run.records.contains { model.problems[$0.id] == nil }
    }

    @ViewBuilder
    private var emptyState: some View {
        if undoableOnly {
            ContentUnavailableView(
                "Nothing to undo",
                systemImage: "arrow.uturn.backward.circle",
                description: Text("Every change Lamlem makes will be listed here.")
            )
        } else {
            ContentUnavailableView(
                "No activity yet",
                systemImage: "clock",
                description: Text("Sorted files will appear here, grouped by day.")
            )
        }
    }
}
