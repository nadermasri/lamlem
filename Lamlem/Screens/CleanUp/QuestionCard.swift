import LamlemCore
import SwiftUI

/// One unsure file at a time, big enough to recognize, with the likely answers as buttons.
struct QuestionCard: View {
    let model: MainModel
    let tidy: Tidy
    let item: Tidy.Item
    let quickLook: (URL) -> Void

    @State private var includesSimilar = false

    var body: some View {
        let asking = tidy.questions
        let similar = tidy.similar(to: item)
        TidyCard {
            HStack {
                Label("Where does this go?", systemImage: "questionmark.circle")
                    .font(TypeStyle.rowTitle)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if asking.count > 1 {
                    Text("\(asking.count) left")
                        .foregroundStyle(.secondary)
                    Button("Keep all here") { tidy.keep(asking, model: model) }
                        .buttonStyle(.link)
                        .help("Leave all of these files where they are and don’t ask again")
                }
            }
            .padding(Spacing.m)
            Divider()
            HStack(alignment: .top, spacing: Spacing.m) {
                Button { quickLook(item.id) } label: { FileThumbnail(url: item.id, size: 168) }
                    .buttonStyle(.plain)
                    .help("Click to look inside")
                    .accessibilityLabel("Quick Look")
                VStack(alignment: .leading, spacing: Spacing.s) {
                    description
                    folders(similar)
                    if let likeness = item.file.likeness, !similar.isEmpty {
                        Toggle(isOn: $includesSimilar) { Text(verbatim: likeness.title(count: similar.count)) }
                    }
                    others(similar, canSkip: asking.count > 1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Spacing.m)
        }
        .onChange(of: item.id) { includesSimilar = false }
        .onAppear { tidy.askedAbout = item.id }
        .onChange(of: item.id) { _, id in tidy.askedAbout = id }
    }

    private var description: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: item.id.lastPathComponent)
                .font(TypeStyle.rowTitle)
                .lineLimit(2)
                .truncationMode(.middle)
            Text(verbatim: item.note)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: [item.file.added.formatted(date: .abbreviated, time: .omitted),
                            item.file.size.formatted(.byteCount(style: .file))].joined(separator: " · "))
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func folders(_ similar: [Tidy.Item]) -> some View {
        let guesses = model.guesses(for: item)
        return VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(Array(guesses.enumerated()), id: \.element.folder) { index, guess in
                Button { move(to: guess.folder, similar) } label: {
                    Label {
                        Text(verbatim: guess.isNew
                            ? String(localized: "New folder “\(guess.folder.lastPathComponent)”")
                            : guess.folder.pathComponents.suffix(2).joined(separator: "/"))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    } icon: {
                        Image(systemName: guess.isNew ? "folder.badge.plus" : "folder")
                    }
                }
                .keyboardShortcut(index == 0 && item.suggestion != nil
                    ? .defaultAction : KeyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command))
                .help(Destination.path(of: guess.folder, in: model.base))
            }
            FolderMenu(title: guesses.isEmpty ? "Choose a folder" : "Another folder", model: model, folderID: tidy.folderID) { move(to: $0, similar) }
                .fixedSize()
        }
    }

    private func others(_ similar: [Tidy.Item], canSkip: Bool) -> some View {
        HStack {
            Button("Keep here") { tidy.keep([item] + included(similar), model: model) }
                .help("Leave it where it is and don’t ask again")
            Button("Move to Trash", systemImage: "trash") {
                Task { await tidy.trash([item] + included(similar), model: model) }
            }
            .keyboardShortcut(.delete, modifiers: .command)
            if canSkip {
                Button("Later") { tidy.skip(item) }
                    .help("Ask about the next file first")
            }
        }
    }

    private func included(_ similar: [Tidy.Item]) -> [Tidy.Item] { includesSimilar ? similar : [] }

    private func move(to folder: URL, _ similar: [Tidy.Item]) {
        Task { await tidy.move(item, with: included(similar), to: folder, model: model) }
    }
}

/// The user's own course folders and people, or any other folder.
private struct FolderMenu: View {
    let title: LocalizedStringKey
    let model: MainModel
    let folderID: String
    let choose: (URL) -> Void

    var body: some View {
        Menu(title) {
            let people = model.peopleFolders(for: folderID)
            if !people.isEmpty {
                Menu("People") {
                    ForEach(people, id: \.url) { person in
                        Button { choose(person.url) } label: { Text(verbatim: person.name) }
                    }
                }
            }
            ForEach(model.filingChoices[folderID] ?? []) { group in
                Menu {
                    Button { choose(group.url) } label: { Text(verbatim: group.name) }
                    if !group.folders.isEmpty { Divider() }
                    ForEach(group.folders, id: \.self) { url in
                        Button { choose(url) } label: { Text(verbatim: url.lastPathComponent) }
                    }
                } label: {
                    Text(verbatim: group.name)
                }
            }
            ForEach(model.places, id: \.self) { url in
                Button { choose(url) } label: { Text(verbatim: Destination.path(of: url, in: model.base)) }
            }
            Divider()
            Button("Other folder…") {
                Task { if let url = await model.chooseDestination() { choose(url) } }
            }
            .disabled(model.library == nil)
        }
    }
}
