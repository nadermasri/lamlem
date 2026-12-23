import CoreGraphics
import Foundation
import Testing
@testable import LamlemCore
@testable import LamlemIntelligence

@Suite struct FaceModelTests {
    /// Made by scripts/face-model.py. Too large for the repository, so its tests only run where it exists.
    private static let file = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../build/face-model/\(FaceModel.fileName)").standardizedFileURL
    private static var hasFile: Bool { FileManager.default.fileExists(atPath: file.path) }

    @Test func anyOtherFileIsRefused() async throws {
        let setup = try Setup()
        let model = FaceModel(folder: try setup.temp.folder("model"))
        await #expect(throws: FaceModel.Problem.self) { try await model.install(from: try setup.add("fake.aar")) }
        #expect(!model.isInstalled)
        #expect(model.makeReader() == nil)
    }

    @Test(.enabled(if: hasFile)) func theModelInstallsReadsAndIsRemoved() async throws {
        let setup = try Setup()
        let folder = try setup.temp.folder("model")
        let model = FaceModel(folder: folder)
        try await model.install(from: Self.file)
        try await model.install(from: Self.file)
        let reader = try #require(model.makeReader())
        await #expect(throws: (any Error).self) {
            try await reader.faces(in: try setup.add("not a picture.jpg"), changed: .now)
        }
        try model.remove()
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test func aTurnedAndSmallerFaceIsPutUpright() throws {
        let points = [CGPoint(x: 38.2946, y: 51.6963), CGPoint(x: 73.5318, y: 51.5014), CGPoint(x: 56.0252, y: 71.7366),
                      CGPoint(x: 41.5493, y: 92.3655), CGPoint(x: 70.7299, y: 92.2041)]
        let moved = CGAffineTransform(translationX: 300, y: 40).rotated(by: 0.4).scaledBy(x: 0.5, y: 0.5)
        let back = try #require(FaceAlignment.transform(from: points.map { $0.applying(moved) }))
        for point in points {
            let result = point.applying(moved).applying(back)
            #expect(abs(result.x - point.x) < 0.001 && abs(result.y - point.y) < 0.001)
        }
    }
}
