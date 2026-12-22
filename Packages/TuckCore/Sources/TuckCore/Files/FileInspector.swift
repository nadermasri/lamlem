import Foundation

public enum FileInspector {
    private static let keys: Set<URLResourceKey> = [
        .isRegularFileKey, .isPackageKey, .isSymbolicLinkKey, .isHiddenKey,
        .fileSizeKey, .addedToDirectoryDateKey, .creationDateKey, .contentModificationDateKey
    ]

    /// Returns nil for anything rules must leave alone: folders, links and hidden files.
    public static func inspect(_ url: URL) -> FileInfo? {
        var fresh = url
        fresh.removeAllCachedResourceValues()
        guard let values = try? fresh.resourceValues(forKeys: keys),
              values.isSymbolicLink != true,
              values.isHidden != true,
              values.isRegularFile == true || values.isPackage == true
        else { return nil }

        let modified = values.contentModificationDate ?? .now
        let created = values.creationDate ?? modified
        return FileInfo(
            url: url,
            size: Int64(values.fileSize ?? 0),
            added: values.addedToDirectoryDate ?? created,
            created: created,
            modified: modified,
            sourceURLs: propertyList("com.apple.metadata:kMDItemWhereFroms", of: url) as? [String] ?? [],
            isScreenshot: propertyList("com.apple.metadata:kMDItemIsScreenCapture", of: url) as? Bool ?? false
        )
    }

    public static func files(in folder: URL) throws -> [URL] {
        try FileManager.default
            .contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private static func propertyList(_ attribute: String, of url: URL) -> Any? {
        let length = getxattr(url.path, attribute, nil, 0, 0, XATTR_NOFOLLOW)
        guard length > 0 else { return nil }
        var data = Data(count: length)
        let read = data.withUnsafeMutableBytes {
            getxattr(url.path, attribute, $0.baseAddress, length, 0, XATTR_NOFOLLOW)
        }
        guard read == length else { return nil }
        return try? PropertyListSerialization.propertyList(from: data, format: nil)
    }
}
