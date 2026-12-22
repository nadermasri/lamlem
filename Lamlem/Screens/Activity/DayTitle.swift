import SwiftUI

struct DayTitle: View {
    let date: Date

    var body: some View {
        if Calendar.current.isDateInToday(date) {
            Text("Today")
        } else if Calendar.current.isDateInYesterday(date) {
            Text("Yesterday")
        } else {
            Text(date, format: .dateTime.weekday(.wide).day().month(.wide).year())
        }
    }
}
