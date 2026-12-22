import CoreGraphics
import QuickLookThumbnailing
import Vision

/// What a file looks like, small enough for the model. Works for pictures, slides, videos and scans.
struct FilePicture: Sendable {
    private static let side = 1024.0

    let image: CGImage

    static func load(_ url: URL) async -> FilePicture? {
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: side, height: side), scale: 1, representationTypes: .thumbnail)
        guard let thumbnail = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request) else { return nil }
        return FilePicture(image: thumbnail.cgImage)
    }

    /// The words in the picture and what macOS recognizes in it. Nil if that is nothing.
    func textAndLabels() -> String? {
        let words = VNRecognizeTextRequest(), labels = VNClassifyImageRequest()
        words.automaticallyDetectsLanguage = true
        guard (try? VNImageRequestHandler(cgImage: image).perform([words, labels])) != nil else { return nil }
        let text = (words.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        let seen = (labels.results ?? []).filter { $0.confidence > 0.3 }.prefix(8)
            .map { $0.identifier.replacing("_", with: " ") }
        guard !text.isEmpty || !seen.isEmpty else { return nil }
        return "A picture. It shows: \(seen.joined(separator: ", ")).\nText in the picture:\n\(text.prefix(2_000))"
    }
}
