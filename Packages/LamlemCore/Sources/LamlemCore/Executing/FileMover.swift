import Foundation

/// Moves and copies that refuse to replace anything. On a conflict they pick a numbered name.
struct FileMover {
    let trash: any Trashing

    private struct NameTaken: Error {}

    func move(_ source: URL, to target: URL) throws -> URL {
        try createParent(of: target)
        return try withFreeName(target) { try moveExclusively(source, to: $0) }
    }

    func copy(_ source: URL, to target: URL) throws -> URL {
        try createParent(of: target)
        return try withFreeName(target) { candidate in
            try placeCopy(of: source, at: candidate)
        }
    }

    /// Copies to the other disk, then moves the original to the Trash instead of deleting it.
    func moveAcrossVolumes(_ source: URL, to target: URL) throws {
        try placeCopy(of: source, at: target)
        do {
            _ = try trash.trash(source)
        } catch {
            // Undo the copy made above, but only while the original is certainly still there.
            if FileIdentity.of(source) != nil { try? FileManager.default.removeItem(at: target) }
            throw error
        }
    }

    private func moveExclusively(_ source: URL, to target: URL) throws {
        // Changing only upper or lower case is the same file on most Macs, not a conflict.
        let onlyCaseDiffers = source.path != target.path
            && source.path.lowercased() == target.path.lowercased()
            && FileIdentity.of(source) == FileIdentity.of(target)
        if onlyCaseDiffers {
            guard rename(source.path, target.path) == 0 else { throw posixError() }
            return
        }
        do {
            try renameWithoutReplacing(source, to: target)
        } catch let error as POSIXError where error.code == .EXDEV {
            try moveAcrossVolumes(source, to: target)
        }
    }

    private func renameWithoutReplacing(_ source: URL, to target: URL) throws {
        if renamex_np(source.path, target.path, UInt32(RENAME_EXCL)) == 0 { return }
        switch errno {
        case EEXIST:
            throw NameTaken()
        case ENOTSUP, EINVAL:
            // Some disk formats lack the atomic check. FileManager also refuses to replace.
            if FileIdentity.of(target) != nil { throw NameTaken() }
            try FileManager.default.moveItem(at: source, to: target)
        default:
            throw posixError()
        }
    }

    /// Builds the copy under a hidden name, so a half-finished file never has the real one.
    private func placeCopy(of source: URL, at target: URL) throws {
        if FileIdentity.of(target) != nil { throw NameTaken() }
        let partial = target.deletingLastPathComponent().appending(path: ".lamlem-\(UUID().uuidString)")
        do {
            try FileManager.default.copyItem(at: source, to: partial)
            try renameWithoutReplacing(partial, to: target)
        } catch {
            // Only ever removes the partial copy made above.
            try? FileManager.default.removeItem(at: partial)
            throw error
        }
    }

    private func createParent(of target: URL) throws {
        try FileManager.default.createDirectory(
            at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    private func withFreeName(_ target: URL, _ body: (URL) throws -> Void) throws -> URL {
        let folder = target.deletingLastPathComponent()
        let base = target.deletingPathExtension().lastPathComponent
        var candidate = target
        var number = 2
        while true {
            do {
                try body(candidate)
                return candidate
            } catch is NameTaken {
                candidate = FileNaming.url(
                    in: folder, base: "\(base) \(number)", fileExtension: target.pathExtension)
                number += 1
            }
        }
    }

    private func posixError() -> POSIXError {
        POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
    }
}
