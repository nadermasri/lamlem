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
                    .disabled(folder.access != .ready || !folder.rules.contains(where: \.isEnabled))
                    .help("Shows what your rules would do with the files already here, then asks.")
            }
            if folder.access == .ready {
                AccessNotice(model: model, rules: folder.rules.filter(\.isEnabled))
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
