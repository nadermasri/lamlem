import LamlemCore
import SwiftUI

struct PackDetail: View {
    let model: MainModel
    let pack: StarterPack

    @State private var rules: [Rule]
    @State private var folderID: String

    init(model: MainModel, pack: StarterPack) {
        self.model = model
        self.pack = pack
        _rules = State(initialValue: model.rules(in: pack))
        _folderID = State(initialValue: model.startingFolderID(for: pack))
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    ForEach(rules) { rule in
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Text(verbatim: rule.name)
                                .font(TypeStyle.rowTitle)
                            Text(verbatim: rule.summary(base: model.base))
                                .font(TypeStyle.secondary)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(pack.title)
                            .font(TypeStyle.title)
                            .accessibilityAddTraits(.isHeader)
                        Text(pack.summary)
                            .font(TypeStyle.body)
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Files it matches now") {
                    AccessNotice(model: model, rules: shownRules)
                    PlanList(model: model, rules: shownRules, folderID: folderID)
                }
            }
            .formStyle(.grouped)
            Divider()
            footer
        }
    }

    private var isOn: Bool { model.isOn(pack, in: folderID) }

    /// Once the pack is on, its saved rules may have been changed.
    private var shownRules: [Rule] {
        isOn ? model.folders.first { $0.id == folderID }?.rules.filter { $0.pack == pack } ?? [] : rules
    }

    private var footer: some View {
        HStack {
            Picker("Folder", selection: $folderID) {
                ForEach(model.folders) { Text(verbatim: $0.name).tag($0.id) }
            }
            .fixedSize()
            Spacer()
            if isOn {
                Label("On", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary)
            } else {
                Button("Turn on") { model.turnOn(pack, rules: rules, in: folderID) }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(Spacing.m)
    }
}
