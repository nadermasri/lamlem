import LamlemCore
import SwiftUI

struct RuleEditor: View {
    let model: MainModel
    let editing: MainModel.Editing

    @Environment(\.dismiss) private var dismiss
    @State private var draft: RuleDraft

    init(model: MainModel, editing: MainModel.Editing) {
        self.model = model
        self.editing = editing
        _draft = State(initialValue: RuleDraft(editing.rule))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                form
                Divider()
                preview
                    .frame(width: 300)
            }
            Divider()
            footer
        }
        .frame(width: 860, height: 600)
    }

    private var form: some View {
        Form {
            if editing.isNew {
                DescribeSection(parser: RuleParser(base: model.base, canReadDocuments: model.canReadDocuments)) {
                    draft.fill(from: $0)
                }
            }
            Section {
                TextField("Name", text: $draft.name)
            }
            Section("If a file matches") {
                Picker("Match", selection: $draft.matchMode) {
                    Text("All conditions").tag(Rule.MatchMode.all)
                    Text("Any condition").tag(Rule.MatchMode.any)
                }
                ForEach($draft.conditions) { $line in
                    ConditionRow(condition: $line.value) { draft.conditions.removeAll { $0.id == line.id } }
                }
                Menu("Add condition") {
                    ForEach(ConditionKind.allCases) { kind in
                        Button(kind.label) { draft.conditions.append(.init(value: kind.starting)) }
                    }
                }
                .fixedSize()
            }
            Section("Then") {
                ForEach($draft.actions) { $line in
                    ActionRow(action: $line.value, model: model) {
                        draft.actions.removeAll { $0.id == line.id }
                    }
                }
                Menu("Add action") {
                    ForEach(ActionKind.allCases) { kind in
                        Button(kind.label) { draft.actions.append(.init(value: kind.starting(base: model.base))) }
                    }
                }
                .fixedSize()
            }
        }
        .formStyle(.grouped)
    }

    private var preview: some View {
        List {
            Section("Preview") {
                AccessNotice(model: model, rules: [draft.rule])
                PlanList(model: model, rules: [draft.rule], folderID: editing.folderID)
            }
        }
        .listStyle(.inset)
    }

    private var footer: some View {
        let problem = draft.problem(base: model.base)
        return HStack {
            if let problem {
                Label(problem.note, systemImage: "info.circle")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Save") {
                if model.save(draft.rule, in: editing.folderID) { dismiss() }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(problem != nil)
        }
        .padding(Spacing.m)
    }
}
