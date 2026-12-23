import LamlemCore
import SwiftUI

/// Shown while files are meant for a folder that is not allowed yet.
struct AccessNotice: View {
    let model: MainModel
    let destination: URL?

    init(model: MainModel, destination: URL?) {
        self.model = model
        self.destination = destination
    }

    init(model: MainModel, rules: [Rule]) {
        self.init(model: model, destination: model.missingDestinations(for: rules).first)
    }

    var body: some View {
        if let destination {
            NoticeRow(text: "Lamlem needs access to \(Destination.path(of: destination, in: model.base)).") {
                Button("Allow…") { Task { await model.allowDestination(destination) } }
            }
        }
    }
}

/// Rules do nothing on their own while new files wait to be cleaned up by hand.
struct WaitingNotice: View {
    let model: MainModel
    let folder: WatchedFolder

    var body: some View {
        if !model.isAutomatic(folder.id), folder.rules.contains(where: \.isEnabled) {
            NoticeRow(text: "New files wait on the Clean up screen.", symbol: "tray") {
                Button("Sort them automatically") { model.setAutomatic(folder.id, true) }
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
    var symbol = "lock"
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(spacing: Spacing.s) {
            Label(text, systemImage: symbol)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            actions
        }
        .padding(Spacing.s)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: Radius.medium))
    }
}
