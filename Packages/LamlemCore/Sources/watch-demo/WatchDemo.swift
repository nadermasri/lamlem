import Foundation
import LamlemCore

// Watches a new temporary folder and prints what would be picked up. Nothing is moved.
let folder = FileManager.default.temporaryDirectory
    .appending(path: "LamlemWatchDemo-\(UUID().uuidString.prefix(8))", directoryHint: .isDirectory)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

let watcher = FolderWatcher(folder: folder)
try await watcher.start()
print("Watching \(folder.path)\nCopy files into it. Press Control-C to stop.")
fflush(stdout)

for await event in watcher.events {
    switch event {
    case .ready(let urls): urls.forEach { print("Ready: \($0.lastPathComponent)") }
    case .folderUnavailable: print("The folder is no longer available.")
    }
    fflush(stdout)
}
