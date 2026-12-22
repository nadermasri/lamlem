import Foundation

/// Small choices kept between launches. Previews change nothing.
struct Preferences {
    private static let welcomeKey = "hasFinishedSetup"

    private let defaults: UserDefaults?

    var hasFinishedWelcome: Bool {
        didSet { defaults?.set(hasFinishedWelcome, forKey: Self.welcomeKey) }
    }

    init(isPreview: Bool) {
        defaults = isPreview ? nil : .standard
        hasFinishedWelcome = isPreview || UserDefaults.standard.bool(forKey: Self.welcomeKey)
    }
}
