import SwiftUI

/// Values separated by commas.
struct ListField: View {
    let label: LocalizedStringKey
    let prompt: String
    @Binding var list: [String]

    var body: some View {
        TextField(label, text: Binding(
            get: { list.joined(separator: ",") },
            set: { list = $0.isEmpty ? [] : $0.split(separator: ",", omittingEmptySubsequences: false).map(String.init) }
        ), prompt: Text(verbatim: prompt))
    }
}

struct RemoveButton: View {
    let action: () -> Void

    var body: some View {
        Button("Remove", systemImage: "minus.circle", action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
    }
}
