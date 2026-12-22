import LamlemCore
import SwiftUI

struct DryRunView: View {
    let model: MainModel
    let rule: Rule

    @Environment(\.dismiss) private var dismiss
    @State private var count: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Dry run of “\(rule.name)”")
                    .font(TypeStyle.title)
                if let count {
                    Text("\(count) files would change. Nothing has been changed.")
                        .foregroundStyle(.secondary)
                }
            }
            if let folder = model.selectedFolder {
                List {
                    PlanList(model: model, rules: [rule], folderID: folder.id) { plans in
                        count = plans.count { if case .planned(_, let steps) = $0.outcome { !steps.isEmpty } else { false } }
                    }
                }
                .listStyle(.bordered)
            }
            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(Spacing.l)
        .frame(width: 520, height: 440)
    }
}
