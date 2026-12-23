import SwiftUI

struct CleanUpFooter: View {
    let model: MainModel
    let folder: WatchedFolder
    let tidy: Tidy

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Divider()
            if model.isPaused { PauseControl(model: model) }
            Toggle(isOn: Binding(get: { model.isAutomatic(folder.id) }, set: { model.setAutomatic(folder.id, $0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sort new files automatically")
                    Text("Only when Lamlem is sure. The rest waits here for you.")
                        .font(TypeStyle.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .disabled(folder.rules.allSatisfy { !$0.isEnabled })
            let kept = model.keptCount(in: tidy.items)
            if kept > 0 {
                HStack(spacing: Spacing.xs) {
                    Text("You kept \(kept) files here.")
                        .foregroundStyle(.secondary)
                    Button("Ask again") { model.askAgain(in: folder) }
                        .buttonStyle(.link)
                }
                .font(TypeStyle.caption)
            }
        }
    }
}
