import Foundation
import Testing
@testable import LamlemCore

private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func entry(_ name: String, size: Int64, inode: UInt64 = 1, modified: TimeInterval = 0) -> FolderEntry {
    FolderEntry(url: URL(fileURLWithPath: "/nonexistent/\(name)"),
                id: .init(device: 1, inode: inode), size: size,
                modified: start.timeIntervalSince1970 + modified)
}

@Suite struct SettleTrackerTests {
    @Test func waitsUntilAFileStopsGrowing() {
        var tracker = SettleTracker(quietPeriod: 5)
        #expect(tracker.update([entry("a", size: 1)], now: start).isEmpty)
        #expect(tracker.update([entry("a", size: 2)], now: start + 4).isEmpty)
        #expect(tracker.update([entry("a", size: 2)], now: start + 8).isEmpty)
        #expect(tracker.update([entry("a", size: 2)], now: start + 9).count == 1)
        #expect(!tracker.isWaiting)
    }

    @Test func reportsOnceEvenAfterARename() {
        var tracker = SettleTracker(quietPeriod: 1)
        _ = tracker.update([entry("a", size: 1)], now: start)
        #expect(tracker.update([entry("a", size: 1)], now: start + 1).count == 1)
        #expect(tracker.update([entry("b", size: 1)], now: start + 9).isEmpty)
    }

    @Test func emptyFilesAreNotWaitedOn() {
        var tracker = SettleTracker(quietPeriod: 1)
        #expect(tracker.update([entry("a", size: 0)], now: start).isEmpty)
        #expect(!tracker.isWaiting)
    }

    @Test func baselineKeepsRecentFilesInPlay() {
        var tracker = SettleTracker(quietPeriod: 5)
        tracker.baseline([entry("old", size: 1, inode: 1, modified: -60),
                          entry("new", size: 1, inode: 2)], now: start)
        let entries = [entry("old", size: 1, inode: 1, modified: -60), entry("new", size: 1, inode: 2)]
        _ = tracker.update(entries, now: start)
        #expect(tracker.update(entries, now: start + 5).map(\.lastPathComponent) == ["new"])
    }

    @Test func recognizesPartialDownloads() {
        let siblings: Set<String> = ["movie.mp4", "movie.mp4.part", "done.pdf"]
        for name in ["x.crdownload", "x.download", "x.PART", "movie.mp4", "~$report.docx"] {
            #expect(PartialDownload.isPartial(name, among: siblings), "\(name)")
        }
        #expect(!PartialDownload.isPartial("done.pdf", among: siblings))
    }
}
