import Foundation

/// Reports new files in one folder once they have finished arriving. It only reads.
public actor FolderWatcher {
    public enum Event: Sendable, Equatable {
        case ready([URL])
        case folderUnavailable
    }

    public nonisolated let events: AsyncStream<Event>

    private let folder: URL
    private let checkInterval: Duration
    private let latency: TimeInterval
    private let includeExisting: Bool
    private let continuation: AsyncStream<Event>.Continuation
    private var tracker: SettleTracker
    private var stream: FolderEventStream?
    private var nextCheck: Task<Void, Never>?
    private var isUnavailable = false

    public init(
        folder: URL,
        quietPeriod: TimeInterval = 5,
        checkInterval: Duration = .seconds(1),
        latency: TimeInterval = 1,
        includeExisting: Bool = false
    ) {
        self.folder = folder
        self.checkInterval = checkInterval
        self.latency = latency
        self.includeExisting = includeExisting
        tracker = SettleTracker(quietPeriod: quietPeriod)
        (events, continuation) = AsyncStream.makeStream()
    }

    public func start() throws {
        guard stream == nil else { return }
        // Listen before the first scan so nothing slips in between.
        stream = try FolderEventStream(folder: folder, latency: latency) { [weak self] in
            Task { await self?.check() }
        }
        do {
            let entries = try FolderScanner.scan(folder)
            if !includeExisting { tracker.baseline(entries, now: .now) }
        } catch {
            stream = nil
            throw error
        }
        check()
    }

    public func stop() {
        stream = nil
        nextCheck?.cancel()
        nextCheck = nil
        continuation.finish()
    }

    /// Runs on each file system event, then on a timer only while something is still settling.
    private func check() {
        guard stream != nil else { return }
        guard let entries = try? FolderScanner.scan(folder) else {
            if !isUnavailable { continuation.yield(.folderUnavailable) }
            isUnavailable = true
            return
        }
        isUnavailable = false

        let ready = tracker.update(entries, now: .now)
        if !ready.isEmpty { continuation.yield(.ready(ready)) }

        guard tracker.isWaiting, nextCheck == nil else { return }
        nextCheck = Task { [weak self, checkInterval] in
            try? await Task.sleep(for: checkInterval)
            guard !Task.isCancelled else { return }
            await self?.scheduledCheck()
        }
    }

    private func scheduledCheck() {
        nextCheck = nil
        check()
    }
}
