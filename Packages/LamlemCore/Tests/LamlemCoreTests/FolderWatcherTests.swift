import Foundation
import Testing
@testable import LamlemCore

private actor Log {
    var events: [FolderWatcher.Event] = []
    func add(_ event: FolderWatcher.Event) { events.append(event) }

    var names: [String] {
        events.flatMap { event -> [String] in
            guard case .ready(let urls) = event else { return [] }
            return urls.map(\.lastPathComponent)
        }
    }
}

private func watch(_ folder: URL) async throws -> (FolderWatcher, Log) {
    let watcher = FolderWatcher(folder: folder, quietPeriod: 0.6, checkInterval: .milliseconds(100), latency: 0.1)
    let log = Log()
    Task { for await event in watcher.events { await log.add(event) } }
    try await watcher.start()
    return (watcher, log)
}

/// Long enough for events, the quiet period and a slow machine.
private func settle() async throws {
    try await Task.sleep(for: .seconds(2))
}

@Suite(.serialized) struct FolderWatcherTests {
    @Test func reportsOnlyNewFilesOnce() async throws {
        let temp = try TempFolder()
        let old = try temp.file("old.txt")
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -60)],
                                              ofItemAtPath: old.path)
        let (watcher, log) = try await watch(temp.url)

        let new = try temp.file("new.txt")
        try await settle()
        try FileManager.default.moveItem(at: new, to: temp.url.appending(path: "renamed.txt"))
        try await settle()

        #expect(await log.names == ["new.txt"])
        await watcher.stop()
    }

    @Test func downloadAppearsUnderItsFinalName() async throws {
        let temp = try TempFolder()
        let (watcher, log) = try await watch(temp.url)

        let partial = try temp.file("video.mp4.crdownload")
        try await settle()
        #expect(await log.names.isEmpty)

        try FileManager.default.moveItem(at: partial, to: temp.url.appending(path: "video.mp4"))
        try await settle()
        #expect(await log.names == ["video.mp4"])
        await watcher.stop()
    }

    @Test func growingFileWaits() async throws {
        let temp = try TempFolder()
        let (watcher, log) = try await watch(temp.url)
        let url = try temp.file("big.bin")
        let handle = try FileHandle(forWritingTo: url)

        for _ in 0..<10 {
            try handle.seekToEnd()
            try handle.write(contentsOf: Data(repeating: 1, count: 100))
            try await Task.sleep(for: .milliseconds(200))
        }
        #expect(await log.names.isEmpty)

        try handle.close()
        try await settle()
        #expect(await log.names == ["big.bin"])
        await watcher.stop()
    }

    @Test func reportsALostFolder() async throws {
        let temp = try TempFolder()
        let inbox = try temp.folder("Inbox")
        let (watcher, log) = try await watch(inbox)

        try FileManager.default.removeItem(at: inbox)
        try await settle()
        #expect(await log.events == [.folderUnavailable])
        await watcher.stop()
    }

    @Test func missingFolderCannotStart() async {
        let watcher = FolderWatcher(folder: URL(fileURLWithPath: "/nonexistent/lamlem"))
        await #expect(throws: (any Error).self) { try await watcher.start() }
    }
}
