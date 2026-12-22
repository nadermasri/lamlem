import SwiftUI

struct MatchList: View {
    let matches: [SampleMatch]

    var body: some View {
        if matches.isEmpty {
            Text("No files match right now.")
                .foregroundStyle(.secondary)
        }
        ForEach(matches) { match in
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: match.fileName)
                Label {
                    Text(verbatim: match.result)
                } icon: {
                    Image(systemName: "arrow.forward")
                }
                .font(TypeStyle.secondary)
                .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .truncationMode(.middle)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(match.fileName) becomes \(match.result)"))
        }
    }
}
