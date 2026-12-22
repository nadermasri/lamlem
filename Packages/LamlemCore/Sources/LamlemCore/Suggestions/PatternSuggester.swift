import Foundation

/// Counts what files have in common. No network and no AI.
public struct PatternSuggester: Suggester {
    private static let enough = (screenshots: 5, installers: 3, name: 4, website: 5)

    public init() {}

    public func suggestions(for files: [FileInfo], in folder: URL, now: Date) async -> [Suggestion] {
        let screenshots = files.filter(\.isScreenshot)
        let age = Double(Suggestion.installerAge) * 86_400
        let installers = files.filter { $0.kind == .installer && now.timeIntervalSince($0.added) > age }
        let rest = files.filter { !$0.isScreenshot && $0.kind != .installer }

        var found: [Suggestion] = []
        if screenshots.count >= Self.enough.screenshots {
            found.append(Suggestion(pattern: .screenshots, count: screenshots.count, parent: "Pictures"))
        }
        if installers.count >= Self.enough.installers {
            found.append(Suggestion(pattern: .oldInstallers, count: installers.count))
        }
        if let (word, files) = NameWords.common(in: rest, atLeast: Self.enough.name) {
            found.append(Suggestion(pattern: .name(word), count: files.count, parent: Self.parent(of: files)))
        }
        if let (host, files) = Websites.common(in: rest, atLeast: Self.enough.website) {
            found.append(Suggestion(pattern: .website(host), count: files.count, parent: Self.parent(of: files)))
        }
        // Swift's sort is stable, so on a tie the more certain pattern stays first.
        return found.sorted { $0.count > $1.count }
    }

    private static func parent(of files: [FileInfo]) -> String {
        switch Set(files.map(\.kind)) {
        case [.image]: "Pictures"
        case [.video]: "Movies"
        case [.audio]: "Music"
        default: "Documents"
        }
    }
}
