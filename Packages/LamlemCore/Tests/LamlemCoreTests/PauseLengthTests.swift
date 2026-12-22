import Foundation
import Testing
@testable import LamlemCore

@Suite struct PauseLengthTests {
    private var paris: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }

    private func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }

    @Test func shortPauses() {
        let now = date("2026-12-22T10:00:00Z")
        #expect(PauseLength.quarterHour.end(from: now) == date("2026-12-22T10:15:00Z"))
        #expect(PauseLength.hour.end(from: now) == date("2026-12-22T11:00:00Z"))
    }

    @Test func untilTomorrowEndsAtLocalMidnight() {
        let end = PauseLength.untilTomorrow.end(from: date("2026-12-22T10:00:00Z"), calendar: paris)
        #expect(end == date("2026-12-22T23:00:00Z"))
    }

    @Test func untilTomorrowOnTheDayClocksGoBack() {
        let end = PauseLength.untilTomorrow.end(from: date("2026-10-24T22:30:00Z"), calendar: paris)
        #expect(end == date("2026-10-25T23:00:00Z"))
    }
}
