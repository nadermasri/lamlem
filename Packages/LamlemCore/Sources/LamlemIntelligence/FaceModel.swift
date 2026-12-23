import AppleArchive
import CoreML
import CryptoKit
import Foundation
import LamlemCore
import System

/// The separate file that tells faces apart. The user downloads it, since the app itself never goes online.
public struct FaceModel: Sendable {
    public enum Problem: Error {
        /// Not the file this version was tested with, or a damaged download.
        case wrongFile
        case notInstalled
    }

    public static let fileName = "Lamlem-face-model-1.aar"
    static let checksum = "fc40599aec4c4117af63d29ba80ab0e950a9fe1e97e4ffb438b2fae8ea3c6a59"

    private let folder: URL

    /// Everything about the model is kept in this folder.
    public init(folder: URL) {
        self.folder = folder
    }

    var compiled: URL { folder.appending(path: "Faces-1.mlmodelc", directoryHint: .isDirectory) }

    public var isInstalled: Bool { FileManager.default.fileExists(atPath: compiled.path) }

    public func makeReader() -> (any FaceReading)? {
        isInstalled ? OnDeviceFaceReader(model: compiled) : nil
    }

    @concurrent
    public func install(from file: URL) async throws {
        let files = FileManager.default
        // A copy, so the file that is unpacked is the one that was checked.
        let work = files.temporaryDirectory.appending(path: "FaceModel-\(UUID().uuidString)", directoryHint: .isDirectory)
        try files.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: work) }
        let archive = work.appending(path: "model.aar")
        try files.copyItem(at: file, to: archive)
        guard try Self.checksum(of: archive) == Self.checksum else { throw Problem.wrongFile }

        let unpacked = work.appending(path: "unpacked", directoryHint: .isDirectory)
        try files.createDirectory(at: unpacked, withIntermediateDirectories: true)
        try Self.unpack(archive, to: unpacked)
        let built = try await MLModel.compileModel(at: unpacked.appending(path: "Faces.mlpackage"))
        defer { try? files.removeItem(at: built) }

        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        if isInstalled { try files.removeItem(at: compiled) }
        try files.moveItem(at: built, to: compiled)
    }

    public func remove() throws {
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
    }

    static func checksum(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256()
        while let data = try handle.read(upToCount: 1 << 20), !data.isEmpty { hash.update(data: data) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private static func unpack(_ archive: URL, to folder: URL) throws {
        guard let source = FilePath(archive), let target = FilePath(folder),
              let bytes = ArchiveByteStream.fileStream(path: source, mode: .readOnly, options: [], permissions: []),
              let plain = ArchiveByteStream.decompressionStream(readingFrom: bytes),
              let entries = ArchiveStream.decodeStream(readingFrom: plain),
              let output = ArchiveStream.extractStream(extractingTo: target, flags: [.ignoreOperationNotPermitted])
        else { throw Problem.wrongFile }
        defer {
            try? output.close()
            try? entries.close()
            try? plain.close()
            try? bytes.close()
        }
        _ = try ArchiveStream.process(readingFrom: entries, writingTo: output)
    }
}
