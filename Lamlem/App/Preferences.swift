import Foundation

/// Small choices kept between launches. Previews keep theirs in memory only.
struct Preferences {
    private static let welcomeKey = "hasFinishedWelcome"
    private static let unwatchedKey = "unwatchedFolders"

    private let defaults: UserDefaults?

    var hasFinishedWelcome: Bool {
        didSet { defaults?.set(hasFinishedWelcome, forKey: Self.welcomeKey) }
    }
    var unwatchedFolders: Set<String> {
        didSet { defaults?.set(unwatchedFolders.sorted(), forKey: Self.unwatchedKey) }
    }

    init(isPreview: Bool) {
        defaults = isPreview ? nil : .standard
        hasFinishedWelcome = isPreview || UserDefaults.standard.bool(forKey: Self.welcomeKey)
        unwatchedFolders = isPreview ? [] : Set(UserDefaults.standard.stringArray(forKey: Self.unwatchedKey) ?? [])
    }
}
