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
    MainWindow(model: MainModel(folderID: "screenshots"))
        .frame(width: 1100, height: 700)
}
#endif
