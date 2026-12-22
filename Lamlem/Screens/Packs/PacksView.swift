import LamlemCore
import SwiftUI

/// The packs on one side, and exactly what the selected one will do on the other.
struct PacksView: View {
    let model: MainModel

    @State private var selection: StarterPack? = .invoices

    var body: some View {
        HStack(spacing: 0) {
            List(StarterPack.allCases, selection: $selection) { pack in
                Label {
                    Text(pack.title)
                } icon: {
                    Image(systemName: model.isOn(pack) ? "checkmark.circle.fill" : pack.symbol)
                }
                .padding(.vertical, Spacing.xxs)
                .accessibilityValue(model.isOn(pack) ? Text("On") : Text(verbatim: ""))
            }
            .listStyle(.sidebar)
            .frame(width: 230)
            Divider()
            if let selection {
                PackDetail(model: model, pack: selection)
                    .id(selection)
            } else {
                Text("Select a pack to see what it does.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

/// The packs on their own, outside the welcome screens.
struct PacksSheet: View {
    let model: MainModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            PacksView(model: model)
            Divider()
            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(Spacing.m)
        }
        .frame(width: 780, height: 560)
    }
}
