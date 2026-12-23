import SwiftUI

struct FolderHeader: View {
    let model: MainModel
    let folder: WatchedFolder

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: folder.name)
                        .font(TypeStyle.title)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(model.filesToday(in: folder)) files tucked away today")
                        .font(TypeStyle.secondary)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Clean up") {
                    model.cleanUp(folder.id)
                    openWindow(id: MainWindow.id)
                }
                .disabled(folder.access != .ready)
                .help("See what these rules would do with the files already here.")
            }
            if folder.access == .ready {
                AccessNotice(model: model, rules: folder.rules.filter(\.isEnabled))
                WaitingNotice(model: model, folder: folder)
            } else {
                FolderProblem(model: model, folder: folder)
            }
            if let suggestion = model.suggestion(for: folder) {
                SuggestionBanner(message: suggestion.message) {
                    model.newRule(from: suggestion.rule(in: model.base, name: suggestion.ruleName))
                } dismiss: {
                    model.dismiss(suggestion, in: folder)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
    }
}
