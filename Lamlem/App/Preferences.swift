import Foundation

/// Small choices kept between launches. Previews change nothing.
struct Preferences {
    private static let welcomeKey = "hasFinishedSetup"
    private static let pauseKey = "pausedUntil"
    private static let dismissedKey = "dismissedSuggestions"
    private static let summaryKey = "wantsWeeklySummary"
    private static let lastSummaryKey = "lastWeeklySummary"

    private static let automaticKey = "automaticFolders"

    private let defaults: UserDefaults?

    var hasFinishedWelcome: Bool {
        didSet { defaults?.set(hasFinishedWelcome, forKey: Self.welcomeKey) }
    }

    var pausedUntil: Date? {
        didSet { defaults?.set(pausedUntil, forKey: Self.pauseKey) }
    }

    /// Suggestions the user does not want, by folder.
    var dismissedSuggestions: [String: [String]] {
        didSet { defaults?.set(dismissedSuggestions, forKey: Self.dismissedKey) }
    }

    var wantsWeeklySummary: Bool {
        didSet { defaults?.set(wantsWeeklySummary, forKey: Self.summaryKey) }
    }

    var lastWeeklySummary: Date? {
        didSet { defaults?.set(lastWeeklySummary, forKey: Self.lastSummaryKey) }
    }

    /// Folders where new files are sorted as they arrive. Nil until it was decided for the first time.
    var automaticFolders: [String]? {
        didSet { defaults?.set(automaticFolders, forKey: Self.automaticKey) }
    }

    init(isPreview: Bool) {
        defaults = isPreview ? nil : .standard
        hasFinishedWelcome = isPreview || UserDefaults.standard.bool(forKey: Self.welcomeKey)
        pausedUntil = defaults?.object(forKey: Self.pauseKey) as? Date
        dismissedSuggestions = defaults?.dictionary(forKey: Self.dismissedKey) as? [String: [String]] ?? [:]
        wantsWeeklySummary = defaults?.bool(forKey: Self.summaryKey) ?? false
        automaticFolders = defaults?.stringArray(forKey: Self.automaticKey)
        lastWeeklySummary = defaults?.object(forKey: Self.lastSummaryKey) as? Date
    }
}
