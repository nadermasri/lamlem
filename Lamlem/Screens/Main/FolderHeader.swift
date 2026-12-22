import SwiftUI

struct FolderHeader: View {
    let model: MainModel
    let folder: WatchedFolder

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
                Button("Sort now") { model.sorting = folder }
                    .disabled(folder.access != .ready)
                    .help("Look through the files already here and choose what happens to them.")
            }
            if folder.access == .ready {
                AccessNotice(model: model, rules: folder.rules.filter(\.isEnabled))
            } else {
                FolderProblem(model: model, folder: folder)
            }
            if model.shouldOfferSmartSorting(folder) {
                SuggestionBanner(message: "Lamlem can look inside each file and pick the right folder for it.",
                                 action: "Set up") {
                    model.choosingSmartFolders = folder
                } dismiss: {
                    model.stopOfferingSmartSorting(folder)
                }
            } else if model.shouldAskAboutFiling(folder) {
                SuggestionBanner(message: "Do you already sort files into your own folders, such as courses or projects?",
                                 action: "Set up") {
                    model.filing = folder
                } dismiss: {
                    model.stopAskingAboutFiling(folder)
                }
            } else if let suggestion = model.suggestion(for: folder) {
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
