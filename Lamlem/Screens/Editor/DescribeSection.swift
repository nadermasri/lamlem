import LamlemCore
import SwiftUI

struct DescribeSection: View {
    let parser: any RuleDescribing
    let onFill: (Rule) -> Void

    @State private var text = ""
    @State private var wasNotUnderstood = false

    var body: some View {
        Section {
            HStack {
                TextField("Describe it", text: $text, prompt: Text("Move PDF invoices to Documents/Invoices"))
                    .onSubmit(fill)
                Button("Fill in", action: fill)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if wasNotUnderstood {
                Text("That was not understood. Try naming a kind of file and a folder, or add them below.")
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text("Works in English for now. Check the result before saving.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func fill() {
        let text = text
        Task {
            let rule = await parser.rule(from: text)
            wasNotUnderstood = rule == nil
            if let rule { onFill(rule) }
        }
    }
}
