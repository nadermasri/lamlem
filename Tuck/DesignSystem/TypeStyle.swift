import SwiftUI

/// Built on system text styles so type follows the user's text size settings.
enum TypeStyle {
    static let title = Font.title2.weight(.semibold)
    static let sectionHeader = Font.subheadline.weight(.semibold)
    static let rowTitle = Font.headline
    static let body = Font.body
    static let secondary = Font.callout
    static let caption = Font.caption
}
