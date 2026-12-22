import SwiftUI

struct MainAlerts: ViewModifier {
    @Bindable var model: MainModel

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "Delete “\(model.deleting?.name ?? "")”?",
                isPresented: isShown($model.deleting),
                presenting: model.deleting
            ) { rule in
                Button("Delete rule", role: .destructive) { model.delete(rule) }
            } message: { _ in
                Text("The rule is removed. Files it already sorted stay where they are.")
            }
            .alert(title, isPresented: isShown($model.problem)) {}
    }

    private var title: LocalizedStringKey {
        switch model.problem {
        case .rulesNotRead: "Your saved rules could not be read. The file was kept, and the starting rules are shown."
        case .notReady: "Lamlem could not prepare its sample files."
        case .rulesNotSaved, nil: "The change could not be saved."
        }
    }

    private func isShown<Value>(_ value: Binding<Value?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }
}
