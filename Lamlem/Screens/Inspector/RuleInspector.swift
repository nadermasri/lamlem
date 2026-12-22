import LamlemCore
import SwiftUI

struct RuleInspector: View {
    let model: MainModel

    var body: some View {
        if let rule = model.selectedRule, let folder = model.selectedFolder {
            Form {
                Section(rule.matchMode == .all ? "If all of these are true" : "If any of these is true") {
                    ForEach(Array(rule.conditions.enumerated()), id: \.offset) { _, condition in
                        Label(condition.phrase.startingUppercase, systemImage: condition.symbol)
                    }
                }
                Section("Then") {
                    ForEach(Array(rule.actions.enumerated()), id: \.offset) { _, action in
                        Label(action.phrase(base: model.base).startingUppercase, systemImage: action.symbol)
                    }
                }
                Section("Preview") {
                    PlanList(model: model, rules: [rule], folderID: folder.id)
                }
                HStack {
                    Button("Edit rule") { model.edit(rule) }
                    Button("Dry run") { model.dryRun = rule }
                }
            }
            .formStyle(.grouped)
        } else {
            ContentUnavailableView(
                "No rule selected",
                systemImage: "slider.horizontal.3",
                description: Text("Select a rule to see what it does.")
            )
        }
    }
}
