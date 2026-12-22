import LamlemCore
import SwiftUI

struct WatchedFolder: Identifiable {
    struct Suggestion {
        let message: LocalizedStringKey
        let rule: Rule
    }

    let id: String
    let name: String
    let symbol: String
    let url: URL
    var access = FolderLibrary.Access.ready
    var rules: [Rule] = []
    var suggestion: Suggestion?
}
