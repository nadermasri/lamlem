import Foundation

/// When the weekly summary is due: Mondays from 9 in the morning.
public enum WeeklySummary {
    public static func isDue(last: Date, now: Date = .now, calendar: Calendar = .current) -> Bool {
        let monday = DateComponents(hour: 9, minute: 0, weekday: 2)
        guard let latest = calendar.nextDate(
            after: now.addingTimeInterval(1), matching: monday, matchingPolicy: .nextTime, direction: .backward)
        else { return false }
        return last < latest
    }
}
