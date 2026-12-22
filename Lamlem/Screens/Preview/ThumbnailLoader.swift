import AppKit
import QuickLookThumbnailing

/// Pictures of what is inside files, made by macOS and kept while the app runs.
@MainActor
enum ThumbnailLoader {
    private static let cache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 600
        return cache
    }()

    static func cached(_ url: URL, size: CGFloat) -> NSImage? {
        cache.object(forKey: key(url, size))
    }

    /// Nil for files macOS cannot draw, which then show their icon.
    static func load(_ url: URL, size: CGFloat, scale: CGFloat) async -> NSImage? {
        if let image = cached(url, size: size) { return image }
        guard let picture = await picture(of: url, size: size, scale: scale) else { return nil }
        let image = NSImage(cgImage: picture, size: .zero)
        cache.setObject(image, forKey: key(url, size))
        return image
    }

    @concurrent
    private nonisolated static func picture(of url: URL, size: CGFloat, scale: CGFloat) async -> CGImage? {
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: size, height: size), scale: scale, representationTypes: .thumbnail)
        return try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).cgImage
    }

    private static func key(_ url: URL, _ size: CGFloat) -> NSString {
        let changed = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        return "\(Int(size))|\(changed?.timeIntervalSince1970 ?? 0)|\(url.path)" as NSString
    }
}
