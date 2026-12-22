import AppKit
import PDFKit
import Vision

/// Reads the text of a PDF, using on-device text recognition for scanned pages.
public enum PDFTextExtractor {
    public enum Failure: Error {
        case unreadable
    }

    public static func text(of url: URL, maxPages: Int = 3) throws -> String {
        guard let document = PDFDocument(url: url), !document.isLocked else { throw Failure.unreadable }
        var pages: [String] = []
        for index in 0..<min(document.pageCount, maxPages) {
            guard let page = document.page(at: index) else { continue }
            let embedded = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            pages.append(embedded.isEmpty ? try recognize(page) : embedded)
        }
        return pages.joined(separator: "\n")
    }

    private static func recognize(_ page: PDFPage) throws -> String {
        let bounds = page.bounds(for: .mediaBox)
        let scale = 2000 / max(bounds.width, bounds.height, 1)
        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        guard let image = page.thumbnail(of: size, for: .mediaBox)
            .cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { return "" }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
