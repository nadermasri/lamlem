import Foundation

/// Folder paths as people type them, always kept inside a base folder.
public enum Destination {
    public static func url(for path: String, in base: URL) -> URL? {
        let parts = path.split(separator: "/")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0 != "~" && $0 != "." }
        guard !parts.isEmpty, !parts.contains("..") else { return nil }
        return parts.reduce(base) { $0.appending(path: $1, directoryHint: .isDirectory) }
    }

    public static func path(of url: URL, in base: URL) -> String {
        let all = url.standardizedFileURL.pathComponents, prefix = base.standardizedFileURL.pathComponents
        guard all.starts(with: prefix) else { return url.path }
        return all.dropFirst(prefix.count).joined(separator: "/")
    }
}
