import Foundation

/// What the watcher needs to know about one item, read without opening it.
struct FolderEntry: Sendable, Equatable {
    struct ID: Hashable, Sendable {
        var device: Int64
        var inode: UInt64
    }

    var url: URL
    var id: ID
    var size: Int64
    var modified: TimeInterval
}

enum FolderScanner {
    /// Top level only. Hidden items, links, plain folders and partial downloads are left out.
    static func scan(_ folder: URL) throws -> [FolderEntry] {
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        let siblings = Set(names)
        return names.compactMap { name in
            guard !name.hasPrefix("."), !PartialDownload.isPartial(name, among: siblings) else { return nil }
            return entry(for: folder.appending(path: name, directoryHint: .notDirectory))
        }
    }

    private static func entry(for url: URL) -> FolderEntry? {
        var info = stat()
        guard lstat(url.path, &info) == 0, info.st_flags & UInt32(UF_HIDDEN) == 0 else { return nil }
        var size = Int64(info.st_size)
        var modified = seconds(info.st_mtimespec)

        switch info.st_mode & S_IFMT {
        case S_IFREG:
            break
        case S_IFDIR:
            guard (try? url.resourceValues(forKeys: [.isPackageKey]).isPackage) == true else { return nil }
            (size, modified) = contents(of: url, modified: modified)
        default:
            return nil
        }

        let id = FolderEntry.ID(device: Int64(info.st_dev), inode: info.st_ino)
        return FolderEntry(url: url, id: id, size: size, modified: modified)
    }

    /// A package's own size and date do not change while files inside it are written.
    private static func contents(of package: URL, modified: TimeInterval) -> (Int64, TimeInterval) {
        var size: Int64 = 0
        var latest = modified
        let enumerator = FileManager.default.enumerator(atPath: package.path)
        while enumerator?.nextObject() != nil {
            guard let attributes = enumerator?.fileAttributes else { continue }
            size += (attributes[.size] as? Int64) ?? 0
            if let date = attributes[.modificationDate] as? Date {
                latest = max(latest, date.timeIntervalSince1970)
            }
        }
        return (size, latest)
    }

    private static func seconds(_ time: timespec) -> TimeInterval {
        TimeInterval(time.tv_sec) + TimeInterval(time.tv_nsec) / 1_000_000_000
    }
}
