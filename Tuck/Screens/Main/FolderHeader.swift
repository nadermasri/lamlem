import SwiftUI

struct FolderHeader: View {
    let folder: SampleFolder

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(folder.name)
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("\(folder.filesToday) files tucked away today")
                    .font(TypeStyle.secondary)
                    .foregroundStyle(.secondary)
            }
            if let suggestion = folder.suggestion {
                SuggestionBanner(message: suggestion)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
    }
}
