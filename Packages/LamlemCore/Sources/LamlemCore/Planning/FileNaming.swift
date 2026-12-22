import Foundation

enum FileNaming {
    /// Leaves room for a numeric suffix and an extension within the 255 byte limit.
    private static let maxBytes = 200

    /// Invisible characters that reorder text, which can make a name read as something it is not.
    private static let directionOverrides = CharacterSet(charactersIn: "\u{202A}"..."\u{202E}")
        .union(CharacterSet(charactersIn: "\u{2066}"..."\u{2069}"))

    static func sanitize(_ name: String) -> String {
        var clean = String(name.unicodeScalars.filter { !directionOverrides.contains($0) }.map { scalar in
            scalar == "/" || scalar == ":" || CharacterSet.controlCharacters.contains(scalar) && scalar.value < 0x2000
                ? "-" : Character(scalar)
        })
        clean = clean.trimmingCharacters(in: .whitespacesAndNewlines)
        while clean.hasPrefix(".") { clean.removeFirst() }
        while clean.utf8.count > maxBytes { clean.removeLast() }
        return clean
    }

    static func url(in folder: URL, base: String, fileExtension: String) -> URL {
        let name = fileExtension.isEmpty ? base : "\(base).\(fileExtension)"
        return folder.appending(path: name, directoryHint: .notDirectory)
    }
}

/// Paths already taken on disk or claimed earlier in the same run.
public struct Reservations: Sendable {
    private var claimed: Set<String> = []

    public init() {}

    func isFree(_ url: URL, replacing source: URL) -> Bool {
        if key(url) == key(source) { return true }
        return !claimed.contains(key(url)) && !FileManager.default.fileExists(atPath: url.path)
    }

    mutating func claim(_ url: URL) {
        claimed.insert(key(url))
    }

    private func key(_ url: URL) -> String {
        url.standardizedFileURL.path.lowercased()
    }
}
