import Foundation

public protocol Trashing: Sendable {
    /// Returns where the item is now, when the system says so.
    func trash(_ url: URL) throws -> URL?
}

public struct SystemTrash: Trashing {
    public init() {}

    public func trash(_ url: URL) throws -> URL? {
        var result: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &result)
        return result as URL?
    }
}
