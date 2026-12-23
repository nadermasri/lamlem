import CoreGraphics
import Vision

/// Turns and scales a face so its eyes, nose and mouth are where the model expects them.
enum FaceAlignment {
    static let side = 112

    /// The positions used to train ArcFace models: eyes, nose tip and corners of the mouth, from the top left.
    private static let expected = [
        CGPoint(x: 38.2946, y: 51.6963), CGPoint(x: 73.5318, y: 51.5014), CGPoint(x: 56.0252, y: 71.7366),
        CGPoint(x: 41.5493, y: 92.3655), CGPoint(x: 70.7299, y: 92.2041)
    ]

    static func points(of face: VNFaceObservation, in image: CGImage) -> [CGPoint]? {
        guard let marks = face.landmarks, let left = marks.leftEye, let right = marks.rightEye,
              let nose = marks.nose, let mouth = marks.outerLips else { return nil }
        let size = CGSize(width: image.width, height: image.height)
        func fromTop(_ region: VNFaceLandmarkRegion2D) -> [CGPoint] {
            region.pointsInImage(imageSize: size).map { CGPoint(x: $0.x, y: size.height - $0.y) }
        }
        let eyes = [center(fromTop(left)), center(fromTop(right))].sorted { $0.x < $1.x }
        let tip = marks.noseCrest.flatMap { fromTop($0).max { $0.y < $1.y } } ?? center(fromTop(nose))
        let lips = fromTop(mouth)
        guard let mouthLeft = lips.min(by: { $0.x < $1.x }), let mouthRight = lips.max(by: { $0.x < $1.x })
        else { return nil }
        return [eyes[0], eyes[1], tip, mouthLeft, mouthRight]
    }

    /// Red, green, blue and an unused byte for each pixel.
    static func crop(_ image: CGImage, points: [CGPoint]) -> [UInt8]? {
        guard let transform = transform(from: points), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let isDrawn = pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.interpolationQuality = .high
            context.setFillColor(CGColor(gray: 1, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: Double(side)))
            context.concatenate(transform)
            context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: Double(image.height)))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        return isDrawn ? pixels : nil
    }

    /// The turn, scale and shift that bring the points closest to the expected ones.
    static func transform(from points: [CGPoint]) -> CGAffineTransform? {
        guard points.count == expected.count else { return nil }
        let from = center(points), to = center(expected)
        var length = 0.0, cosine = 0.0, sine = 0.0
        for (point, target) in zip(points, expected) {
            let x = point.x - from.x, y = point.y - from.y
            let u = target.x - to.x, v = target.y - to.y
            length += x * x + y * y
            cosine += x * u + y * v
            sine += x * v - y * u
        }
        guard length > 0 else { return nil }
        let c = cosine / length, s = sine / length
        return CGAffineTransform(a: c, b: s, c: -s, d: c,
                                 tx: to.x - (c * from.x - s * from.y), ty: to.y - (s * from.x + c * from.y))
    }

    private static func center(_ points: [CGPoint]) -> CGPoint {
        let count = Double(max(points.count, 1))
        return CGPoint(x: points.reduce(0) { $0 + $1.x } / count, y: points.reduce(0) { $0 + $1.y } / count)
    }
}
