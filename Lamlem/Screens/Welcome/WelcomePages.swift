import SwiftUI

struct WelcomeIntro: View {
    var body: some View {
        WelcomePage(title: "Welcome to Lamlem", message: "New files find their place, by rules you choose.") {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
        } content: {
            WelcomePoint(symbol: "slider.horizontal.3", title: "You make the rules",
                         text: "Move, rename, copy or tag files by name, kind, age or what a PDF says.")
            WelcomePoint(symbol: "eye", title: "You see it first",
                         text: "Every rule shows which files it matches before it is turned on.")
            WelcomePoint(symbol: "arrow.uturn.backward", title: "You can undo it",
                         text: "Every change is listed. Files are never deleted, only moved to the Trash.")
        }
    }
}

struct WelcomeAccess: View {
    var body: some View {
        WelcomePage(title: "macOS keeps your folders private",
                    message: "Lamlem can only open the folders you give it.") {
            WelcomeSymbol(name: "lock.shield")
        } content: {
            WelcomePoint(symbol: "hand.raised", title: "You choose each folder",
                         text: "A macOS window opens with the folder already selected. Click Allow to let Lamlem use it.")
            WelcomePoint(symbol: "folder.badge.questionmark", title: "Destinations need it too",
                         text: "When a rule moves files into a new place, Lamlem asks for that folder first.")
            WelcomePoint(symbol: "gearshape", title: "You can take it back",
                         text: "Settings lists every folder Lamlem can use, and lets you remove any of them.")
        }
    }
}

struct WelcomeFolders: View {
    let model: MainModel

    var body: some View {
        WelcomePage(title: "Which folders should Lamlem watch?",
                    message: "Only new files are sorted. What is there now stays put.") {
            WelcomeSymbol(name: "folder")
        } content: {
            ForEach(["Downloads", "Desktop"], id: \.self) { name in
                let url = model.base.appending(path: name, directoryHint: .isDirectory)
                if !model.isWatching(url) {
                    row(FileManager.default.displayName(atPath: url.path), symbol: "folder") {
                        Button("Choose…") { Task { await model.addFolder(startingAt: url) } }
                    }
                }
            }
            ForEach(model.folders) { folder in
                row(folder.name, symbol: folder.symbol) {
                    Label("Watching", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
            if model.library != nil {
                Button("Add another folder") { Task { await model.addFolder() } }
                    .buttonStyle(.link)
            }
        }
    }

    private func row(_ name: String, symbol: String, @ViewBuilder trailing: () -> some View) -> some View {
        HStack {
            Label { Text(verbatim: name) } icon: { Image(systemName: symbol) }
            Spacer()
            trailing()
        }
        .padding(Spacing.s)
        .background(Palette.cardFill, in: RoundedRectangle(cornerRadius: Radius.medium))
    }
}

struct WelcomePacks: View {
    let model: MainModel

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: Spacing.xxs) {
                Text("Pick starter packs")
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Ready-made rules. You can change or delete them later, or skip this.")
                    .foregroundStyle(.secondary)
            }
            .padding(Spacing.m)
            Divider()
            if model.folders.isEmpty {
                ContentUnavailableView("Add a folder first", systemImage: "folder.badge.plus",
                                       description: Text("Go back to choose one, or do it later."))
            } else {
                PacksView(model: model)
            }
        }
    }
}
