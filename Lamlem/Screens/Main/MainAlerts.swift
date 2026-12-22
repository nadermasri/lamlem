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
            .confirmationDialog(
                "Stop watching “\(model.removing?.name ?? "")”?",
                isPresented: isShown($model.removing),
                presenting: model.removing
            ) { folder in
                Button("Remove folder", role: .destructive) {
                    if let id = UUID(uuidString: folder.id) { model.removeFolder(id) }
                }
            } message: { _ in
                Text("Its rules are deleted. Your files stay where they are.")
            }
            .alert(title, isPresented: isShown($model.problem)) {}
    }

    private var title: LocalizedStringKey {
        switch model.problem {
        case .rulesNotRead: "Your saved rules could not be read. The file was kept under another name."
        case .notReady: "Lamlem could not open its own files, so nothing will be sorted."
        case .foldersNotRead: "Your list of folders could not be read. The file was kept under another name."
        case .folderNotSaved: "Access to the folder could not be saved."
        case .wrongFolder: "That folder does not contain the destination, so nothing was changed."
        case .logNotSaved: "The activity log could not be written, so sorting stopped."
        case .rulesNotSaved, nil: "The change could not be saved."
        }
    }

    private func isShown<Value>(_ value: Binding<Value?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }
}
