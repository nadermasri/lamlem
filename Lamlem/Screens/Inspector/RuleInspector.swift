import SwiftUI

struct RuleInspector: View {
    let rule: SampleRule?

    var body: some View {
        if let rule {
            Form {
                Section("If a file matches") {
                    ForEach(rule.conditions) { StepRow(step: $0) }
                }
                Section("Then") {
                    ForEach(rule.actions) { StepRow(step: $0) }
                }
                Section("Preview") {
                    MatchList(matches: rule.matches)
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
