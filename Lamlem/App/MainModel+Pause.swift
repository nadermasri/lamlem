import Foundation
import LamlemCore

extension MainModel {
    var isPaused: Bool { pausedUntil != nil }

    func pause(for length: PauseLength) {
        setPause(until: length.end(from: .now))
    }

    func resume() {
        setPause(until: nil)
    }

    /// Files that arrive meanwhile wait, and are sorted once the pause is over.
    func setPause(until date: Date?) {
        pauseTimer?.cancel()
        pauseTimer = nil
        guard let date, date > .now else {
            pausedUntil = nil
            sortWaiting()
            return
        }
        pausedUntil = date
        pauseTimer = Task { [weak self] in
            // This clock keeps running while the Mac sleeps.
            try? await Task.sleep(for: .seconds(date.timeIntervalSinceNow), clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.resume()
        }
    }
}
