import QuickLook
import SwiftUI

/// A small picture of a file's content, or its icon until that is ready.
struct FileThumbnail: View {
    let url: URL
    let size: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var image: NSImage?

    var body: some View {
        Image(nsImage: image ?? NSWorkspace.shared.icon(forFile: url.path))
            .resizable()
            .aspectRatio(contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: image == nil ? 0 : Radius.small / 2))
            .overlay {
                // White pages would have no edge otherwise.
                if image != nil { RoundedRectangle(cornerRadius: Radius.small / 2).strokeBorder(Palette.separator) }
            }
            .frame(width: size, height: size)
            .task(id: url) {
                image = nil
                image = await ThumbnailLoader.load(url, size: size, scale: displayScale)
            }
    }
}

/// A thumbnail that opens Quick Look, for use in lists.
struct PreviewThumbnail: View {
    let url: URL
    var size: CGFloat = 32

    @State private var shown: URL?

    var body: some View {
        Button { shown = url } label: { FileThumbnail(url: url, size: size) }
            .buttonStyle(.plain)
            .help("Quick Look")
            .accessibilityLabel("Quick Look")
            .quickLookPreview($shown)
    }
}
