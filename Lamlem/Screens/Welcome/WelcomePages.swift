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

struct WelcomeFolders: View {
    let model: MainModel

    var body: some View {
        WelcomePage(title: "Which folders should Lamlem watch?", message: "You can change this later.") {
            WelcomeSymbol(name: "folder")
        } content: {
            ForEach(model.folders) { folder in
                Toggle(isOn: Binding(get: { model.isWatched(folder.id) },
                                     set: { model.setWatched(folder.id, $0) })) {
                    Label(folder.name, systemImage: folder.symbol)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.switch)
                .padding(Spacing.s)
                .background(Palette.cardFill, in: RoundedRectangle(cornerRadius: Radius.medium))
            }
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
                         text: "macOS will ask you to pick the folders to watch, and the folders files are moved into.")
            WelcomePoint(symbol: "desktopcomputer", title: "Files stay on this Mac",
                         text: "Lamlem has no account and no server. What is in your files is never sent anywhere.")
            WelcomePoint(symbol: "info.circle", title: "Not in this version yet",
                         text: "For now Lamlem works on its own sample files, so macOS will not ask you anything.")
        }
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
            PacksView(model: model)
        }
    }
}
