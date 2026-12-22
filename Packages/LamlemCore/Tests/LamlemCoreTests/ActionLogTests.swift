import Foundation
import Testing
@testable import LamlemCore

private func record(_ name: String) -> ActionRecord {
    ActionRecord(id: UUID(), runID: UUID(), date: .now, ruleID: UUID(), ruleName: "r", operation: .move,
                 source: URL(fileURLWithPath: "/nonexistent/\(name)"),
                 destination: URL(fileURLWithPath: "/nonexistent/to/\(name)"),
                 identity: FileIdentity(device: 1, inode: 2, size: 3, modified: 1_800_000_000.123_456),
                 previousTags: nil, newTags: nil, status: .started)
}

@Suite struct ActionLogTests {
    @Test func survivesRelaunchAndAHalfWrittenLine() async throws {
        let temp = try TempFolder()
        let url = temp.url.appending(path: "log.jsonl")
        let done = record("done.txt"), unfinished = record("unfinished.txt"), later = record("later.txt")

        let first = try ActionLog(url: url)
        try await first.start(done)
        try await first.finish(done.id, destination: done.destination, identity: done.identity)
        try await first.start(unfinished)
        let expected = await first.records

        let handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(#"{"started":{"_0":{"id""#.utf8))
        try handle.close()

        let second = try ActionLog(url: url)
        #expect(await second.records == expected)
        #expect(await second.unreadableLines == 1)
        try await second.start(later)

        let third = try ActionLog(url: url)
        #expect(await third.records.map(\.status) == [.done, .started, .started])
        #expect(await third.records.last == later)
    }
}
