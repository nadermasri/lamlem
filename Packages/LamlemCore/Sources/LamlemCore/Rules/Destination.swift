import Foundation

/// Folder paths as people type them: inside a base folder, or in full when they start with a slash.
public enum Destination {
    public static func url(for path: String, in base: URL) -> URL? {
        let parts = path.split(separator: "/")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0 != "~" && $0 != "." }
        guard !parts.isEmpty, !parts.contains("..") else { return nil }
        let start = path.hasPrefix("/") ? URL(filePath: "/", directoryHint: .isDirectory) : base
        return parts.reduce(start) { $0.appending(path: $1, directoryHint: .isDirectory) }
    }

    public static func path(of url: URL, in base: URL) -> String {
        let all = url.standardizedFileURL.pathComponents, prefix = base.standardizedFileURL.pathComponents
        guard all.starts(with: prefix) else { return url.path }
        return all.dropFirst(prefix.count).joined(separator: "/")
    }
}
