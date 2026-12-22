import Foundation

/// Tells whether a path still holds the same, unmodified file.
public struct FileIdentity: Codable, Sendable, Equatable {
    public var device: Int64
    public var inode: UInt64
    public var size: Int64
    public var modified: TimeInterval

    /// True for the same file even if its contents were edited in place.
    func isSameFile(as other: FileIdentity) -> Bool {
        device == other.device && inode == other.inode
    }

    public static func of(_ url: URL) -> FileIdentity? {
        var info = stat()
        guard lstat(url.path, &info) == 0 else { return nil }
        let time = info.st_mtimespec
        return FileIdentity(
            device: Int64(info.st_dev),
            inode: info.st_ino,
            size: Int64(info.st_size),
            modified: TimeInterval(time.tv_sec) + TimeInterval(time.tv_nsec) / 1_000_000_000
        )
    }
}
