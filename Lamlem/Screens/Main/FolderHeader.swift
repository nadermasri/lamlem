import SwiftUI

struct FolderHeader: View {
    let model: MainModel
    let folder: WatchedFolder

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(folder.name)
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("\(model.filesToday(in: folder)) files tucked away today")
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
            }
            if let suggestion = folder.suggestion {
                SuggestionBanner(message: suggestion.message) { model.newRule(from: suggestion.rule) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
    }
}
