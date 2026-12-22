#if DEBUG
import SwiftUI

#Preview("Main window, light") {
    MainWindow(model: MainModel(), activity: ActivityModel())
        .frame(width: 1100, height: 700)
        .preferredColorScheme(.light)
}

#Preview("Main window, dark") {
    MainWindow(model: MainModel(), activity: ActivityModel())
        .frame(width: 1100, height: 700)
        .preferredColorScheme(.dark)
}

#Preview("Arabic, right to left") {
    MainWindow(model: MainModel(), activity: ActivityModel())
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("French") {
    MainWindow(model: MainModel(), activity: ActivityModel())
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "fr"))
}

#Preview("Empty folder") {
    MainWindow(model: MainModel(folderID: "screenshots"), activity: ActivityModel())
        .frame(width: 1100, height: 700)
}

@MainActor
private func library(_ item: SidebarItem) -> MainModel {
    let model = MainModel()
    model.sidebarSelection = item
    return model
}

#Preview("Activity") {
    MainWindow(model: library(.activity), activity: ActivityModel())
        .frame(width: 1100, height: 700)
}

#Preview("Undo, Arabic") {
    MainWindow(model: library(.undo), activity: ActivityModel())
        .frame(width: 1100, height: 700)
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}
#endif
