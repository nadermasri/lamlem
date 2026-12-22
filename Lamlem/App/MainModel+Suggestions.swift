import Foundation
import LamlemCore

extension MainModel {
    /// The best suggestion the user has not turned down.
    func suggestion(for folder: WatchedFolder) -> Suggestion? {
        guard folder.access == .ready else { return nil }
        let dismissed = preferences.dismissedSuggestions[folder.id] ?? []
        return suggestions[folder.id]?.first { !dismissed.contains($0.key) }
    }

    func dismiss(_ suggestion: Suggestion, in folder: WatchedFolder) {
        preferences.dismissedSuggestions[folder.id, default: []].append(suggestion.key)
    }

    /// Looks at file names, dates and download addresses in the background. Only the latest search counts.
    func findSuggestions() {
        suggestionSearch?.cancel()
        let folders = folders.filter { $0.access == .ready }
        let base = base
        suggestionSearch = Task { [weak self] in
            // Files often arrive in groups.
            try? await Task.sleep(for: .milliseconds(500))
            var found: [String: [Suggestion]] = [:]
            for folder in folders {
                guard !Task.isCancelled else { return }
                found[folder.id] = try? await Self.search(folder, base: base)
            }
            guard !Task.isCancelled else { return }
            self?.suggestions = found
        }
    }

    @concurrent
    private nonisolated static func search(_ folder: WatchedFolder, base: URL) async throws -> [Suggestion] {
        try await PatternSuggester().suggestions(for: folder.url, rules: folder.rules, base: base)
    }
}
