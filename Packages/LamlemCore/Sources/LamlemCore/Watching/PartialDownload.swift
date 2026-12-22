import Foundation

public enum PartialDownload {
    private static let extensions: Set<String> = ["crdownload", "download", "part", "partial", "tmp", "aria2"]

    /// True for download-in-progress files, and for a final name that still has one beside it.
    public static func isPartial(_ name: String, among siblings: Set<String>) -> Bool {
        if name.hasPrefix("~$") { return true }
        if extensions.contains((name as NSString).pathExtension.lowercased()) { return true }
        return extensions.contains { siblings.contains("\(name).\($0)") }
    }
}
