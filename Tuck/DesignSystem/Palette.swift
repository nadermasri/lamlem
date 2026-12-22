import SwiftUI

/// Semantic colors. Selection and primary actions follow the system accent color.
enum Palette {
    static let accent = Color.accentColor
    static let suggestion = Color(.suggestionAccent)
    static let suggestionFill = suggestion.opacity(0.12)
    static let separator = Color(nsColor: .separatorColor)
    static let cardFill = Color(nsColor: .controlBackgroundColor)
}
