import Foundation
import LamlemCore

/// Watches folders and hands over new files once they have finished arriving.
@MainActor
final class FolderSorter {
    private var watchers: [String: (url: URL, watcher: FolderWatcher, task: Task<Void, Never>)] = [:]

    /// Starts and stops watchers so that exactly these folders are watched.
    func watch(_ folders: [WatchedFolder], onNewFiles: @escaping @MainActor ([URL], String) async -> Void,
               onUnavailable: @escaping @MainActor () -> Void) {
        let wanted = Dictionary(folders.map { ($0.id, $0.url) }, uniquingKeysWith: { first, _ in first })
        for (id, current) in watchers where wanted[id] != current.url {
            stop(current.watcher, current.task)
            watchers[id] = nil
        }
        for (id, url) in wanted where watchers[id] == nil {
            let watcher = FolderWatcher(folder: url)
            let task = Task {
                do { try await watcher.start() } catch { return onUnavailable() }
                for await event in watcher.events {
                    guard !Task.isCancelled else { return }
                    switch event {
                    case .ready(let files): await onNewFiles(files, id)
                    case .folderUnavailable: onUnavailable()
                    }
                }
            }
            watchers[id] = (url, watcher, task)
        }
    }

    private func stop(_ watcher: FolderWatcher, _ task: Task<Void, Never>) {
        task.cancel()
        Task { await watcher.stop() }
    }
}
