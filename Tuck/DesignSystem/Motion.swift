import SwiftUI

enum Motion {
    static let quick = Animation.easeOut(duration: 0.15)
    static let standard = Animation.snappy(duration: 0.25)

    /// Returns nil when the user has asked for reduced motion.
    static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }
}
