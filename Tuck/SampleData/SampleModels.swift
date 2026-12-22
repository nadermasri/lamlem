import SwiftUI

/// Display-only models for the design. The engine package replaces them in Step 2.
struct SampleFolder: Identifiable {
    let id: String
    let name: LocalizedStringKey
    let symbol: String
    let filesToday: Int
    var rules: [SampleRule]
    var suggestion: LocalizedStringKey?
}

struct SampleRule: Identifiable {
    let id: String
    let name: LocalizedStringKey
    let summary: LocalizedStringKey
    let symbol: String
    let filesThisWeek: Int
    var isOn: Bool
    let conditions: [SampleStep]
    let actions: [SampleStep]
    let matches: [SampleMatch]
}

struct SampleStep: Identifiable {
    let id = UUID()
    let symbol: String
    let text: LocalizedStringKey
}

struct SampleMatch: Identifiable {
    let id = UUID()
    let fileName: String
    let result: String
}
