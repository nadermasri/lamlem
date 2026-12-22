import Foundation

/// How long sorting can be paused for.
public enum PauseLength: CaseIterable, Sendable {
    case quarterHour, hour, untilTomorrow

    public func end(from now: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .quarterHour: return now.addingTimeInterval(15 * 60)
        case .hour: return now.addingTimeInterval(60 * 60)
        case .untilTomorrow:
            // Days are not always 24 hours long.
            let today = calendar.startOfDay(for: now)
            return calendar.date(byAdding: .day, value: 1, to: today) ?? now.addingTimeInterval(86_400)
        }
    }
}
