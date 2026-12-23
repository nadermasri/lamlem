#if DEBUG
import SwiftUI

#Preview("Main window, light") {
    MainWindow(model: MainModel())
        .frame(width: 1100, height: 700)
        .preferredColorScheme(.light)
}

#Preview("Main window, dark") {
    MainWindow(model: MainModel())
        .frame(width: 1100, height: 700)
        .preferredColorScheme(.dark)
}

#Preview("Arabic, right to left") {
    MainWindow(model: MainModel())
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("French") {
    MainWindow(model: MainModel())
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "fr"))
}

#Preview("Empty folder") {
    MainWindow(model: MainModel(selection: .folder("screenshots")))
        .frame(width: 1100, height: 700)
}

#Preview("Activity") {
    MainWindow(model: MainModel(selection: .activity))
        .frame(width: 1100, height: 700)
}

#Preview("Undo, Arabic") {
    MainWindow(model: MainModel(selection: .undo))
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Starter packs") {
    PacksPreview { PacksSheet(model: $0) }
}

#Preview("Gallery") {
    PacksPreview { ReviewView(model: $0, folder: $0.folders[0]) }
}

#Preview("Smart sorting") {
    PacksPreview { SmartSetup(model: $0, folder: $0.folders[0]) }
}

#Preview("People") {
    PacksPreview { PeopleSetup(model: $0, folder: $0.folders[0]) }
}

#Preview("My folders") {
    PacksPreview { FilingSetup(model: $0, folder: $0.folders[0]) }
}

#Preview("Menu bar") {
    PacksPreview { MenuBarView(model: $0) }
}

#Preview("Welcome") {
    PacksPreview { WelcomeView(model: $0) }
}

private struct PacksPreview<Content: View>: View {
    @ViewBuilder let content: (MainModel) -> Content
    @State private var model = MainModel()

    var body: some View {
        Group {
            if !model.folders.isEmpty { content(model) }
        }
        .task { await model.load() }
    }
}

#Preview("Rule editor") {
    EditorPreview()
}

private struct EditorPreview: View {
    @State private var model = MainModel()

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
