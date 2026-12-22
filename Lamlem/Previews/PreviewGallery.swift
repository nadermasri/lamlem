#if DEBUG
import SwiftUI

#Preview("Main window, light") {
    MainWindow(model: MainModel(isPreview: true))
        .frame(width: 1100, height: 700)
        .preferredColorScheme(.light)
}

#Preview("Main window, dark") {
    MainWindow(model: MainModel(isPreview: true))
        .frame(width: 1100, height: 700)
        .preferredColorScheme(.dark)
}

#Preview("Arabic, right to left") {
    MainWindow(model: MainModel(isPreview: true))
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("French") {
    MainWindow(model: MainModel(isPreview: true))
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "fr"))
}

#Preview("Empty folder") {
    MainWindow(model: MainModel(selection: .folder("screenshots"), isPreview: true))
        .frame(width: 1100, height: 700)
}

#Preview("Activity") {
    MainWindow(model: MainModel(selection: .activity, isPreview: true))
        .frame(width: 1100, height: 700)
}

#Preview("Undo, Arabic") {
    MainWindow(model: MainModel(selection: .undo, isPreview: true))
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Rule editor") {
    EditorPreview()
}

private struct EditorPreview: View {
    @State private var model = MainModel(isPreview: true)

    var body: some View {
        Group {
            if let rule = model.selectedRule {
                RuleEditor(model: model, editing: .init(rule: rule, folderID: "downloads", isNew: false))
            }
        }
        .task { await model.load() }
    }
}
#endif
