import Foundation
import LamlemCore

extension MainModel {
    /// Opens the system's folder picker. Returns the watched folder's id, or nil if nothing was chosen.
    @discardableResult
    func addFolder(startingAt url: URL? = nil) async -> String? {
        guard let library, let chosen = await FolderPicker.choose(
            startingAt: url ?? base,
            message: String(localized: "Choose a folder for Lamlem to watch."))
        else { return nil }
        let places = places
        let id = attempt {
            let entry = try library.allow(chosen, isWatched: true)
            foldersChanged()
            sidebarSelection = .folder(entry.id.uuidString)
            cleaningID = entry.id.uuidString
            return entry.id.uuidString
        }
        if id != nil, !places.isEmpty { await setPlaces(places) }
        return id
    }

    func chooseAgain(_ id: UUID) async {
        guard let library, let entry = library.entries.first(where: { $0.id == id }),
              let chosen = await FolderPicker.choose(
                startingAt: entry.url,
                message: String(localized: "Choose “\(entry.url.lastPathComponent)” again so Lamlem can use it."))
        else { return }
        attempt {
            try library.allow(chosen, isWatched: entry.grant.isWatched, replacing: id)
            foldersChanged()
            sortWaiting()
        }
    }

    /// Asks for a folder that holds the destination, which is all a rule needs.
    func allowDestination(_ destination: URL) async {
        guard let library, let chosen = await FolderPicker.choose(
            startingAt: suggestedFolder(for: destination),
            message: String(localized: "Allow a folder that contains \(Destination.path(of: destination, in: base))."))
        else { return }
        guard AllowedFolders([chosen]).contains(destination) else { return problem = .wrongFolder }
        attempt {
            try library.allow(chosen, isWatched: false)
            foldersChanged()
            sortWaiting()
        }
    }

    /// Lets the user pick any folder for a rule, and remembers access to it.
    func chooseDestination() async -> URL? {
        guard let chosen = await FolderPicker.choose(
            startingAt: base, message: String(localized: "Choose where files go."))
        else { return nil }
        if let library, !library.allowed.contains(chosen) {
            attempt {
                try library.allow(chosen, isWatched: false)
                foldersChanged()
                sortWaiting()
            }
        }
        return chosen
    }

    func removeAccess(_ id: UUID) {
        attempt {
            try library?.removeAccess(id)
            foldersChanged()
        }
    }

    /// Stops watching a folder and deletes its rules. Files stay where they are.
    func removeFolder(_ id: UUID) {
        attempt {
            try library?.forget(id)
            deleteRules(in: id.uuidString)
            preferences.dismissedSuggestions[id.uuidString] = nil
            setAutomatic(id.uuidString, false)
            tidies[id.uuidString] = nil
            foldersChanged()
        }
    }

    func missingDestinations(for rules: [Rule]) -> [URL] {
        library?.allowed.missing(for: rules) ?? []
    }

    func isWatching(_ url: URL) -> Bool {
        folders.contains { $0.url.standardizedFileURL.path == url.standardizedFileURL.path }
    }

    /// The folder in the home folder, such as Documents, since the exact one may not exist yet.
    private func suggestedFolder(for destination: URL) -> URL {
        let path = Destination.path(of: destination, in: base)
        guard !path.hasPrefix("/"), let first = path.split(separator: "/").first else { return destination }
        return base.appending(path: String(first), directoryHint: .isDirectory)
    }

    @discardableResult
    private func attempt<Value>(_ work: () throws -> Value) -> Value? {
        do {
            return try work()
        } catch {
            problem = .folderNotSaved
            return nil
        }
    }
}
