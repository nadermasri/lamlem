import LamlemCore
import SwiftUI

struct RuleListView: View {
    @Bindable var model: MainModel
    let folder: WatchedFolder

    var body: some View {
        VStack(spacing: 0) {
            FolderHeader(model: model, folder: folder)
            if folder.rules.isEmpty {
                ContentUnavailableView {
                    Label("No rules yet", systemImage: "tray")
                } description: {
                    Text("A rule tells Lamlem where new files in this folder belong.")
                } actions: {
                    Button("Browse starter packs") { model.isShowingPacks = true }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxHeight: .infinity)
            } else {
                list
            }
        }
    }

    private var list: some View {
        List(selection: $model.selectedRuleID) {
            ForEach(folder.rules) { rule in
                RuleRow(
                    rule: rule, summary: rule.summary(base: model.base),
                    filesThisWeek: model.filesThisWeek(rule),
                    isOn: Binding(get: { rule.isEnabled }, set: { model.setRule(rule.id, isOn: $0) })
                )
                .tag(rule.id)
            }
            .onMove { model.moveRules(from: $0, to: $1) }
        }
        .listStyle(.inset)
        .onDeleteCommand { model.deleting = model.selectedRule }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let rule = rule(in: ids) {
                Button("Edit rule") { model.edit(rule) }
                Button("Dry run") { model.dryRun = rule }
                Divider()
                Button("Move up") { model.move(rule, by: -1) }
                    .disabled(!model.canMove(rule, by: -1))
                Button("Move down") { model.move(rule, by: 1) }
                    .disabled(!model.canMove(rule, by: 1))
                Divider()
                Button("Delete rule", role: .destructive) { model.deleting = rule }
            }
        } primaryAction: { ids in
            if let rule = rule(in: ids) { model.edit(rule) }
        }
    }

    private func rule(in ids: Set<UUID>) -> Rule? {
        folder.rules.first { ids.contains($0.id) }
    }
}
