import AppKit
import Foundation
@testable import LamlemCore

/// A throwaway folder. Tests never touch real user folders.
final class TempFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appending(path: "LamlemTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func file(_ name: String, bytes: Int = 4) throws -> URL {
        let target = url.appending(path: name)
        try Data(repeating: 0x41, count: bytes).write(to: target)
        return target
    }

    func folder(_ name: String) throws -> URL {
        let target = url.appending(path: name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        return target
    }

    @discardableResult
    func pdf(_ name: String, text: String, scanned: Bool = false) throws -> URL {
        let target = url.appending(path: name)
        var box = CGRect(x: 0, y: 0, width: 595, height: 842)
        let pdf = CGContext(target as CFURL, mediaBox: &box, nil)!
        pdf.beginPDFPage(nil)
        if scanned {
            let bitmap = CGContext(
                data: nil, width: 1190, height: 1684, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )!
            bitmap.setFillColor(.white)
            bitmap.fill(CGRect(x: 0, y: 0, width: 1190, height: 1684))
            bitmap.scaleBy(x: 2, y: 2)
            draw(text, in: bitmap)
            pdf.draw(bitmap.makeImage()!, in: box)
        } else {
            draw(text, in: pdf)
        }
        pdf.endPDFPage()
        pdf.closePDF()
        return target
    }

    private func draw(_ text: String, in context: CGContext) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        NSAttributedString(
            string: text,
            attributes: [.font: NSFont.systemFont(ofSize: 22), .foregroundColor: NSColor.black]
        ).draw(in: CGRect(x: 50, y: 50, width: 500, height: 740))
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Every path below the folder with its size, to prove that nothing changed.
    func snapshot() -> [String] {
        let enumerator = FileManager.default.enumerator(atPath: url.path)!
        return enumerator.compactMap { $0 as? String }.sorted().map { path in
            let size = (enumerator.fileAttributes?[.size] as? Int) ?? 0
            return "\(path):\(size)"
        }
    }
}

struct FakeClassifier: DocumentClassifying {
    var insight = DocumentInsight(type: .invoice, vendor: "Northwind")

    func classify(text: String) async throws -> DocumentInsight { insight }
}

struct FailingClassifier: DocumentClassifying {
    struct Failure: Error {}

    func classify(text: String) async throws -> DocumentInsight { throw Failure() }
}

let utc = TimeZone(identifier: "UTC")!

func makeInfo(
    _ name: String,
    size: Int64 = 100,
    ageInDays: Double = 0,
    now: Date = .now,
    sources: [String] = [],
    screenshot: Bool = false
) -> FileInfo {
    let date = now.addingTimeInterval(-ageInDays * 86_400)
    return FileInfo(
        url: URL(fileURLWithPath: "/nonexistent/\(name)"), size: size,
        added: date, created: date, modified: date,
        sourceURLs: sources, isScreenshot: screenshot
    )
}

extension FilePlan {
    var steps: [PlannedStep] {
        if case .planned(_, let steps) = outcome { steps } else { [] }
    }

    var holdReason: HoldReason? {
        if case .held(_, let reason) = outcome { reason } else { nil }
    }
}
