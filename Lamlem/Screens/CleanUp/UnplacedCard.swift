import SwiftUI

/// Files Lamlem has no idea about. They are not worth a question each, unless the user wants that.
struct UnplacedCard: View {
    let model: MainModel
    let tidy: Tidy

    var body: some View {
        let files = tidy.unplaced
        TidyCard {
            HStack(spacing: Spacing.s) {
                Image(systemName: "tray")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .frame(width: Spacing.xl)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(files.count) files without a clear place")
                        .font(TypeStyle.rowTitle)
                    Text("They stay here unless you choose a folder.")
                        .font(TypeStyle.secondary)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                Button("Go through them") { tidy.isGoingThroughAll = true }
                    .buttonStyle(.borderless)
                    .help("Look at these files one by one")
                Button("Keep here") { tidy.keep(files, model: model) }
                    .help("Leave all of these files where they are and don’t ask again")
            }
            .padding(Spacing.m)
        }
    }
}
