import Foundation

/// Finds files with exactly the same contents. Remembers comparisons, since reading large files takes time.
public actor CopyFinder {
    private struct Pair: Hashable {
        let first: FileIdentity
        let second: FileIdentity
    }

    private var known: [Pair: Bool] = [:]

    public init() {}

    /// Every extra copy, with the file that stays.
    public func copies(among files: [FileInfo]) -> [URL: URL] {
        var found: [URL: URL] = [:]
        for group in Dictionary(grouping: files.filter(Self.canCompare), by: \.size).values where group.count > 1 {
            var originals: [FileInfo] = []
            for file in group.sorted(by: Self.isBetterToKeep) {
                guard !Task.isCancelled else { return [:] }
                if let original = originals.first(where: { isSame($0.url, file.url) }) {
                    found[file.url] = original.url
                } else {
                    originals.append(file)
                }
            }
        }
        return found
    }

    /// Reads both files again, for a last check before one of them goes to the Trash.
    public static func isStillCopy(_ copy: URL, of original: URL) -> Bool {
        guard let first = FileIdentity.of(copy), let second = FileIdentity.of(original),
              first.size > 0, first.size == second.size, first.device != second.device || first.inode != second.inode
        else { return false }
        return FileManager.default.contentsEqual(atPath: copy.path, andPath: original.path)
    }

    private func isSame(_ first: URL, _ second: URL) -> Bool {
        guard let one = FileIdentity.of(first), let two = FileIdentity.of(second) else { return false }
        let pair = Pair(first: one, second: two)
        if let answer = known[pair] { return answer }
        let answer = Self.isStillCopy(second, of: first)
        known[pair] = answer
        return answer
    }

    /// Apps and other packages have no size of their own. Files that are only in iCloud would have to be downloaded.
    private static func canCompare(_ file: FileInfo) -> Bool {
        var info = stat()
        return file.size > 0 && lstat(file.url.path, &info) == 0
            && info.st_mode & S_IFMT == S_IFREG && info.st_flags & UInt32(SF_DATALESS) == 0
    }

    private static func isBetterToKeep(_ first: FileInfo, _ second: FileInfo) -> Bool {
        let marks = (copyMark(first.baseName), copyMark(second.baseName))
        if marks.0 != marks.1 { return marks.0 < marks.1 }
        if first.added != second.added { return first.added < second.added }
        return first.url.path.localizedStandardCompare(second.url.path) == .orderedAscending
    }

    /// 2 for names such as "report (1)" or "report copy". 1 for "report 2", which may also be the real name, as in "Lecture 2".
    static func copyMark(_ name: String) -> Int {
        let name = name.lowercased()
        if name.contains(/(\(\d+\)|[\s\-_](copy|copie|نسخة)(\s\d+)?)$/) { return 2 }
        return name.contains(/[\s\-_]\d{1,2}$/) ? 1 : 0
    }
}
