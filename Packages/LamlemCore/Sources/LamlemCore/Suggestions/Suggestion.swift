import Foundation

/// A pattern noticed in a folder that a rule could take care of.
public struct Suggestion: Sendable, Equatable {
    public enum Pattern: Sendable, Hashable {
        case screenshots
        case oldInstallers
        case name(String)
        case website(String)
    }

    public static let installerAge = 14

    public var pattern: Pattern
    public var count: Int
    /// The folder in the home folder where such files fit, such as Pictures.
    var parent: String

    public init(pattern: Pattern, count: Int, parent: String = "Documents") {
        self.pattern = pattern
        self.count = count
        self.parent = parent
    }

    /// Stays the same as the number of files changes, so a dismissed suggestion stays dismissed.
    public var key: String {
        switch pattern {
        case .screenshots: "screenshots"
        case .oldInstallers: "oldInstallers"
        case .name(let word): "name:" + word.foldedForMatching
        case .website(let host): "website:" + host
        }
    }

    public func rule(in base: URL, name: String) -> Rule {
        func move(_ folders: String...) -> Action {
            .move(to: folders.reduce(base) { $0.appending(path: $1, directoryHint: .isDirectory) })
        }
        return switch pattern {
        case .screenshots:
            Rule(name: name, conditions: [.isScreenshot], actions: [move("Pictures", "Screenshots")])
        case .oldInstallers:
            Rule(name: name, conditions: [.kind(.installer), .olderThan(days: Self.installerAge, since: .added)],
                 actions: [.moveToTrash])
        case .name(let word):
            Rule(name: name, conditions: [.nameContains(word)], actions: [move(parent, word)])
        case .website(let host):
            Rule(name: name, conditions: [.sourceDomain(host)], actions: [move(parent, host)])
        }
    }
}

extension String {
    /// Matches how rules compare names: ignoring case and accents.
    var foldedForMatching: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }
}
