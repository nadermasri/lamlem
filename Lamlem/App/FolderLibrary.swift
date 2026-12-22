import Foundation
import LamlemCore
import Observation

/// The folders macOS lets the app use, remembered between launches.
@MainActor
@Observable
final class FolderLibrary {
    enum Access {
        case ready
        /// Access was removed, or macOS no longer accepts it.
        case denied
        /// The folder was deleted, or its disk is not connected.
        case missing
    }

    struct Entry: Identifiable {
        var grant: FolderGrant
        var access: Access

        var id: UUID { grant.id }
        var url: URL { grant.url }
    }

    private(set) var entries: [Entry] = []

    private let store: GrantStore

    init(store: GrantStore) {
        self.store = store
    }

    var allowed: AllowedFolders {
        AllowedFolders(entries.filter { $0.access == .ready }.map(\.url))
    }

    func load() throws {
        entries = try store.load().map(open)
    }

    /// Tries again to reach folders that were not available, such as after connecting a disk.
    func refresh() {
        for index in entries.indices {
            let entry = entries[index]
            if entry.access != .ready {
                entries[index] = open(entry.grant)
            } else if !isReachable(entry.url) {
                entry.url.stopAccessingSecurityScopedResource()
                entries[index].access = .missing
            }
        }
    }

    /// Call with a folder from the system's folder picker, which is what grants access to it.
    @discardableResult
    func allow(_ url: URL, isWatched: Bool, replacing id: UUID? = nil) throws -> Entry {
        let bookmark = try url.bookmarkData(options: .withSecurityScope)
        let same = entries.firstIndex {
            $0.id == id || $0.url.standardizedFileURL.path == url.standardizedFileURL.path
        }
        var grant = same.map { entries[$0].grant } ?? FolderGrant(url: url, isWatched: isWatched, bookmark: nil)
        grant.url = url
        grant.bookmark = bookmark
        grant.isWatched = grant.isWatched || isWatched
        try save { grants in
            if let index = grants.firstIndex(where: { $0.id == grant.id }) {
                grants[index] = grant
            } else {
                grants.append(grant)
            }
        }
        if let same, entries[same].access == .ready { entries[same].url.stopAccessingSecurityScopedResource() }
        let entry = open(grant)
        if let same { entries[same] = entry } else { entries.append(entry) }
        return entry
    }

    /// Gives access back. A watched folder stays in the list, so its rules are kept.
    func removeAccess(_ id: UUID) throws {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        guard entries[index].grant.isWatched else { return try forget(id) }
        try save { grants in
            if let index = grants.firstIndex(where: { $0.id == id }) { grants[index].bookmark = nil }
        }
        close(entries[index])
        entries[index].grant.bookmark = nil
        entries[index].access = .denied
    }

    func forget(_ id: UUID) throws {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        try save { $0.removeAll { $0.id == id } }
        close(entries[index])
        entries.remove(at: index)
    }

    /// Saves first, so what is shown is what will be there after a restart.
    private func save(_ change: (inout [FolderGrant]) -> Void) throws {
        var grants = entries.map(\.grant)
        change(&grants)
        try store.save(grants)
    }

    private func open(_ grant: FolderGrant) -> Entry {
        var grant = grant
        guard let bookmark = grant.bookmark else { return Entry(grant: grant, access: .denied) }
        var isStale = false
        let resolved: URL
        do {
            resolved = try URL(resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
                               relativeTo: nil, bookmarkDataIsStale: &isStale)
        } catch {
            return Entry(grant: grant, access: .missing)
        }
        guard resolved.startAccessingSecurityScopedResource() else { return Entry(grant: grant, access: .denied) }
        guard isReachable(resolved) else {
            resolved.stopAccessingSecurityScopedResource()
            return Entry(grant: grant, access: .missing)
        }
        grant.url = resolved
        if isStale, let fresh = try? resolved.bookmarkData(options: .withSecurityScope) { grant.bookmark = fresh }
        return Entry(grant: grant, access: .ready)
    }

    private func close(_ entry: Entry) {
        if entry.access == .ready { entry.url.stopAccessingSecurityScopedResource() }
    }

    private func isReachable(_ url: URL) -> Bool {
        (try? FileManager.default.contentsOfDirectory(atPath: url.path)) != nil
    }
}
