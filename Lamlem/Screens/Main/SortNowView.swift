import LamlemCore
import SwiftUI

/// Lists what the rules would do with files already in the folder, and only then sorts them.
struct SortNowView: View {
    let model: MainModel
    let folder: WatchedFolder

    @Environment(\.dismiss) private var dismiss
    @State private var plans: [FilePlan]?
    @State private var isSorting = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Sort “\(folder.name)” now")
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Nothing changes until you click Sort. You can undo it afterwards.")
                    .foregroundStyle(.secondary)
            }
            list
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Sort \(count) files") {
                    isSorting = true
                    Task {
                        await model.sort(plans ?? [], in: folder.id)
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(count == 0)
            }
            .disabled(isSorting)
        }
        .padding(Spacing.l)
        .frame(width: 560, height: 480)
        .task { plans = await model.plansForSorting(folder.id) }
    }

    @ViewBuilder
    private var list: some View {
        if let plans, plans.isEmpty {
            ContentUnavailableView("Nothing to sort", systemImage: "checkmark.circle",
                                   description: Text("No file here matches your rules."))
        } else if let plans {
            List(plans, id: \.file) { PlanRow(plan: $0, base: model.base) }
                .listStyle(.bordered)
        } else {
            ProgressView("Checking files")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var count: Int {
        (plans ?? []).count { if case .planned = $0.outcome { true } else { false } }
    }
}
