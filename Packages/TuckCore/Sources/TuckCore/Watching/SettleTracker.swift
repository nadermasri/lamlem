import Foundation

/// Decides which items have stopped changing. Each item is reported once, even if renamed later.
struct SettleTracker {
    private struct Pending {
        var size: Int64
        var modified: TimeInterval
        var unchangedSince: Date
    }

    let quietPeriod: TimeInterval
    private var pending: [FolderEntry.ID: Pending] = [:]
    private var handled: Set<FolderEntry.ID> = []

    init(quietPeriod: TimeInterval) {
        self.quietPeriod = quietPeriod
    }

    var isWaiting: Bool { !pending.isEmpty }

    /// Treats settled items as already there. Recently written ones are still followed.
    mutating func baseline(_ entries: [FolderEntry], now: Date) {
        for entry in entries where entry.size > 0 && now.timeIntervalSince1970 - entry.modified >= quietPeriod {
            handled.insert(entry.id)
        }
    }

    mutating func update(_ entries: [FolderEntry], now: Date) -> [URL] {
        var ready: [URL] = []
        var stillPending: [FolderEntry.ID: Pending] = [:]

        // Empty items are often placeholders. Writing to one triggers a new event.
        for entry in entries where entry.size > 0 && !handled.contains(entry.id) {
            var state = pending[entry.id]
                ?? Pending(size: entry.size, modified: entry.modified, unchangedSince: now)
            if state.size != entry.size || state.modified != entry.modified {
                state = Pending(size: entry.size, modified: entry.modified, unchangedSince: now)
            }
            if now.timeIntervalSince(state.unchangedSince) >= quietPeriod {
                ready.append(entry.url)
                handled.insert(entry.id)
            } else {
                stillPending[entry.id] = state
            }
        }

        pending = stillPending
        return ready.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
