import LamlemCore
import SwiftUI

/// Shown while rules move files into a folder that is not allowed yet.
struct AccessNotice: View {
    let model: MainModel
    let rules: [Rule]

    var body: some View {
        if let destination = model.missingDestinations(for: rules).first {
            NoticeRow(text: "Lamlem needs access to \(Destination.path(of: destination, in: model.base)).") {
                Button("Allow…") { Task { await model.allowDestination(destination) } }
            }
        }
    }
}

/// Shown when a watched folder cannot be opened.
struct FolderProblem: View {
    let model: MainModel
    let folder: WatchedFolder

    var body: some View {
        NoticeRow(text: folder.access == .missing
            ? "This folder was deleted, or its disk is not connected. Its rules are waiting."
            : "Lamlem has no access to this folder. Its rules are waiting.") {
            Button("Choose again…") {
                Task { if let id = UUID(uuidString: folder.id) { await model.chooseAgain(id) } }
            }
        }
    }
}

private struct NoticeRow<Actions: View>: View {
    let text: LocalizedStringKey
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(spacing: Spacing.s) {
            Label(text, systemImage: "lock")
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            actions
        }
        .padding(Spacing.s)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: Radius.medium))
    }
}
