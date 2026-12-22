import SwiftUI

struct StepRow: View {
    let step: SampleStep

    var body: some View {
        Label(step.text, systemImage: step.symbol)
    }
}
