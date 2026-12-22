import LamlemCore
import SwiftUI

struct PauseControl: View {
    let model: MainModel

    var body: some View {
        if let end = model.pausedUntil {
            HStack {
                Label("Paused until \(end.formatted(date: .omitted, time: .shortened))", systemImage: "pause.circle")
                    .help("New files wait, and are sorted when the pause ends.")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Resume") { model.resume() }
            }
        } else {
            Menu("Pause sorting") {
                Button("For 15 minutes") { model.pause(for: .quarterHour) }
                Button("For 1 hour") { model.pause(for: .hour) }
                Button("Until tomorrow") { model.pause(for: .untilTomorrow) }
            }
            .disabled(model.folders.isEmpty)
        }
    }
}
