import Foundation

/// Small choices kept between launches. Previews change nothing.
struct Preferences {
    private static let welcomeKey = "hasFinishedSetup"
    private static let pauseKey = "pausedUntil"

    private let defaults: UserDefaults?

    var hasFinishedWelcome: Bool {
        didSet { defaults?.set(hasFinishedWelcome, forKey: Self.welcomeKey) }
    }

    var pausedUntil: Date? {
        didSet { defaults?.set(pausedUntil, forKey: Self.pauseKey) }
    }

    init(isPreview: Bool) {
        defaults = isPreview ? nil : .standard
        hasFinishedWelcome = isPreview || UserDefaults.standard.bool(forKey: Self.welcomeKey)
        pausedUntil = defaults?.object(forKey: Self.pauseKey) as? Date
    }
}
