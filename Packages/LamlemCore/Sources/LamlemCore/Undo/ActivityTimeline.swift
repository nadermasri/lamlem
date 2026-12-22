import Foundation

public struct ActivityRun: Identifiable, Sendable, Equatable {
    public var id: UUID
    public var date: Date
    public var records: [ActionRecord]
}

public struct ActivityDay: Identifiable, Sendable, Equatable {
    public var date: Date
    public var runs: [ActivityRun]
    public var id: Date { date }
}

public enum ActivityTimeline {
    /// Newest day and run first. Inside a run, changes stay in the order they happened.
    public static func days(from records: [ActionRecord], calendar: Calendar = .current) -> [ActivityDay] {
        let runs = Dictionary(grouping: records, by: \.runID).compactMap { id, records in
            records.first.map { ActivityRun(id: id, date: $0.date, records: records) }
        }
        return Dictionary(grouping: runs) { calendar.startOfDay(for: $0.date) }
            .map { ActivityDay(date: $0, runs: $1.sorted { $0.date > $1.date }) }
            .sorted { $0.date > $1.date }
    }
}
