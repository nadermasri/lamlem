import Foundation

extension ActionRecord {
    /// The first folder that undoing needs but may not use. The Trash is always available.
    public func folderMissingForUndo(_ allowed: AllowedFolders) -> URL? {
        let files: [URL?] = switch operation {
        case .move, .rename: [source, destination]
        case .copy: [destination]
        case .addTags, .moveToTrash: [source]
        }
        return files.compactMap { $0?.deletingLastPathComponent() }.first { !allowed.contains($0) }
    }
}
