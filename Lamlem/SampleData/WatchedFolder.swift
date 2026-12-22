import LamlemCore
import SwiftUI

struct WatchedFolder: Identifiable {
    struct Suggestion {
        let message: LocalizedStringKey
        let rule: Rule
    }

    let id: String
    let name: LocalizedStringKey
    let symbol: String
    let url: URL
    var rules: [Rule]
    var suggestion: Suggestion?
}
