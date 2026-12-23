import LamlemCore
import SwiftUI

/// The files some rules match right now and what would happen to each. Updates as the rules change.
struct PlanList: View {
    let model: MainModel
    let rules: [Rule]
    let folderID: String
    var onChange: ([FilePlan]) -> Void = { _ in }

    @State private var plans: [FilePlan]?
    @State private var isChecking = true

    /// Everything that affects the result. The name does not.
    private struct Key: Equatable {
        var tested: [Rule]
        var folderID: String
        var order: [UUID]
        var others: [Bool]
        var records: Int

        @MainActor
        init(_ tested: [Rule], _ model: MainModel, _ folderID: String) {
            self.tested = tested.map { rule in
                var rule = rule.tidied
                rule.name = ""
                return rule
            }
            self.folderID = folderID
            let rules = model.folders.first { $0.id == folderID }?.rules ?? []
            order = rules.map(\.id)
            others = rules.map(\.isEnabled)
            records = model.activity.revision
        }
    }

    var body: some View {
        if rules.contains(where: \.looksInside) {
            Text("Open Sort now to see where each file would go.")
                .foregroundStyle(.secondary)
        } else {
            list
        }
    }

    private var list: some View {
        Group {
            if let plans {
                if plans.isEmpty, !isChecking {
                    Text("No files match right now.")
                        .foregroundStyle(.secondary)
                }
                ForEach(plans, id: \.file) { PlanRow(plan: $0, base: model.base) }
            }
            if isChecking {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel("Checking files")
            }
        }
        .task(id: Key(rules, model, folderID)) {
            isChecking = true
            // Waits for a pause in typing.
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            let latest = await model.plans(for: rules, in: folderID)
            guard !Task.isCancelled else { return }
            plans = latest
            isChecking = false
            onChange(latest)
        }
    }
}

struct PlanRow: View {
    let plan: FilePlan
    let base: URL

    var body: some View {
        HStack(spacing: Spacing.s) {
            PreviewThumbnail(url: plan.file)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: plan.file.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Label(line, systemImage: "arrow.forward")
                        .font(TypeStyle.secondary)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var lines: [String] {
        switch plan.outcome {
        case .noMatch: []
        case .held(_, let reason): [reason.note]
        case .planned(_, let steps):
            steps.isEmpty
                ? [String(localized: "Already in place")]
                : steps.map { $0.phrase(base: base).startingUppercase }
        }
    }
}
