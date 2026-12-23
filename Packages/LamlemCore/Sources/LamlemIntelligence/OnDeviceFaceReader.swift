import CoreML
import ImageIO
import LamlemCore
import Vision

/// Finds faces with Vision, then describes each one with the face model. Nothing leaves the Mac.
actor OnDeviceFaceReader: FaceReading {
    private struct Key: Hashable {
        let picture: URL
        let changed: Date
    }

    private static let longestSide = 2400
    private static let smallestFace = 50.0
    /// Faces much smaller than the largest one are people in the background.
    private static let smallestShare = 0.4
    private static let limit = 5_000

    private let url: URL
    private var model: MLModel?
    private var known: [Key: [FacePrint]] = [:]

    init(model url: URL) {
        self.url = url
    }

    func faces(in picture: URL, changed: Date) throws -> [FacePrint] {
        let key = Key(picture: picture, changed: changed)
        if let prints = known[key] { return prints }
        try Task.checkCancellation()
        let prints = try read(picture)
        if known.count >= Self.limit { known.removeAll() }
        known[key] = prints
        return prints
    }

    private func read(_ picture: URL) throws -> [FacePrint] {
        guard let image = Self.load(picture) else { throw CocoaError(.fileReadCorruptFile) }
        let request = VNDetectFaceLandmarksRequest()
        try VNImageRequestHandler(cgImage: image).perform([request])
        let found = (request.results ?? []).map { (face: $0, width: $0.boundingBox.width * Double(image.width)) }
        let largest = found.map(\.width).max() ?? 0
        return try found
            .filter { $0.width >= max(Self.smallestFace, largest * Self.smallestShare) }
            .compactMap { found in
                guard let points = FaceAlignment.points(of: found.face, in: image),
                      let pixels = FaceAlignment.crop(image, points: points) else { return nil }
                return try print(of: pixels)
            }
    }

    private func print(of pixels: [UInt8]) throws -> FacePrint? {
        let model = try loadModel()
        let side = FaceAlignment.side
        let input = try MLMultiArray(shape: [1, 3, side as NSNumber, side as NSNumber], dataType: .float32)
        let strides = input.strides.map(\.intValue)
        input.withUnsafeMutableBufferPointer(ofType: Float.self) { values, _ in
            for y in 0..<side {
                for x in 0..<side {
                    for channel in 0..<3 {
                        let value = Float(pixels[(y * side + x) * 4 + channel])
                        values[channel * strides[1] + y * strides[2] + x * strides[3]] = (value - 127.5) / 127.5
                    }
                }
            }
        }
        let result = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["face": input]))
        guard let output = result.featureValue(for: "embedding")?.multiArrayValue else { return nil }
        return FacePrint((0..<output.count).map { output[$0].floatValue })
    }

    private func loadModel() throws -> MLModel {
        if let model { return model }
        let model = try MLModel(contentsOf: url)
        self.model = model
        return model
    }

    private static func load(_ url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide
        ] as CFDictionary)
    }
}
