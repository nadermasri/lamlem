import SwiftUI

struct RuleListView: View {
    @Bindable var model: MainModel
    let folder: SampleFolder

    var body: some View {
        VStack(spacing: 0) {
            FolderHeader(folder: folder)
            if folder.rules.isEmpty {
                ContentUnavailableView {
                    Label("No rules yet", systemImage: "tray")
                } description: {
                    Text("A rule tells Lamlem where new files in this folder belong.")
                } actions: {
                    Button("New rule") {}
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxHeight: .infinity)
            } else {
                List(selection: $model.selectedRuleID) {
                    ForEach(folder.rules) { rule in
                        RuleRow(rule: rule, isOn: isOn(rule))
                            .tag(rule.id)
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    private func isOn(_ rule: SampleRule) -> Binding<Bool> {
        Binding(get: { rule.isOn }, set: { model.setRule(rule.id, isOn: $0) })
    }
}
