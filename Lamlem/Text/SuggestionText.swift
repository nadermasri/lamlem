import LamlemCore
import SwiftUI

extension Suggestion {
    var message: LocalizedStringKey {
        switch pattern {
        case .screenshots: "\(count) screenshots have piled up here. Keep them together?"
        case .oldInstallers: "\(count) installers have been here for more than two weeks. Clear them out?"
        case .name(let word): "\(count) files here have “\(word)” in their name. Keep them together?"
        case .website(let host): "\(count) files here came from \(host). Keep them together?"
        }
    }

    var ruleName: String {
        switch pattern {
        case .screenshots: StarterPack.RuleName.screenshots.label
        case .oldInstallers: StarterPack.RuleName.oldInstallers.label
        case .name(let word): word
        case .website(let host): host
        }
    }
}
