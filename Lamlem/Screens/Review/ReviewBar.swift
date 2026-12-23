import LamlemCore
import SwiftUI

/// What to do with the selected files.
struct ReviewBar: View {
    let review: Review
    let model: MainModel
    let folder: WatchedFolder

    var body: some View {
        let selected = review.selection
        HStack(spacing: Spacing.s) {
            Text("\(selected.count) selected")
                .foregroundStyle(.secondary)
            Button("Select all") { review.selection = Set(review.shown.map(\.id)) }
            Button("Clear selection") { review.selection = [] }
                .disabled(selected.isEmpty)
            Spacer()
            Group {
                Button("Accept") { Task { await review.accept(selected, model: model) } }
                    .disabled(!review.items.contains { selected.contains($0.id) && $0.suggestion != nil })
                Button("Leave here") { review.leave(selected) }
                Button("Move to Trash", systemImage: "trash") {
                    Task { await review.choose(.moveToTrash, for: selected, model: model) }
                }
                MoveMenu(review: review, model: model, folder: folder, urls: selected)
                    .fixedSize()
                Button("Follow rules") { review.followRules(selected) }
            }
            .disabled(selected.isEmpty)
        }
        .controlSize(.small)
    }
}

/// The same choices for one file, in its context menu.
struct ReviewChoices: View {
    let review: Review
    let model: MainModel
    let folder: WatchedFolder
    let urls: Set<URL>

    var body: some View {
        if let suggestion = review.items.first(where: { urls.contains($0.id) })?.suggestion {
            Button("Accept") { Task { await review.accept(urls, model: model) } }
            if suggestion.isNew {
                Button("Name the new folder…") { review.renaming = suggestion.folder }
            }
            Divider()
        }
        Button("Leave here") { review.leave(urls) }
        MoveMenu(review: review, model: model, folder: folder, urls: urls)
        Button("Follow rules") { review.followRules(urls) }
        Divider()
        Button("Move to Trash", role: .destructive) {
            Task { await review.choose(.moveToTrash, for: urls, model: model) }
        }
    }
}

/// The user's own course folders, folders used just now, or any other folder.
struct MoveMenu: View {
    let review: Review
    let model: MainModel
    let folder: WatchedFolder
    let urls: Set<URL>

    var body: some View {
        Menu("Move to") {
            let people = model.peopleFolders(for: folder.id)
            if !people.isEmpty {
                Menu("People") {
                    ForEach(people, id: \.url) { person in
                        Button { move(to: person.url) } label: { Text(verbatim: person.name) }
                    }
                }
            }
            ForEach(model.filingChoices[folder.id] ?? []) { group in
                Menu {
                    Button { move(to: group.url) } label: { Text(verbatim: group.name) }
                    if !group.folders.isEmpty { Divider() }
                    ForEach(group.folders, id: \.self) { url in
                        Button { move(to: url) } label: { Text(verbatim: url.lastPathComponent) }
                    }
                } label: {
                    Text(verbatim: group.name)
                }
            }
            if !review.recentFolders.isEmpty {
                Divider()
                ForEach(review.recentFolders, id: \.self) { url in
                    Button { move(to: url) } label: { Text(verbatim: Destination.path(of: url, in: model.base)) }
                }
            }
            Divider()
            Button("Other folder…") {
                Task { if let url = await model.chooseDestination() { move(to: url) } }
            }
            .disabled(model.library == nil)
        }
    }

    private func move(to url: URL) {
        Task { await review.choose(.move(to: url), for: urls, model: model) }
    }
}
