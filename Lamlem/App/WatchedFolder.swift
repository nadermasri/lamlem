import Foundation
import LamlemCore

struct WatchedFolder: Identifiable {
    let id: String
    let name: String
    let symbol: String
    let url: URL
    var access = FolderLibrary.Access.ready
    var rules: [Rule] = []
}
