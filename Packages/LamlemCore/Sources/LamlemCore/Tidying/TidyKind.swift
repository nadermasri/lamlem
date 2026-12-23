import Foundation

/// What a group of files has in common, so all of them can be accepted at once.
public enum TidyKind: Sendable, Hashable {
    case folder(URL)
    case newFolder(URL)
    case copies
    case installers
    /// By one of the user's rules.
    case trash
    /// Renamed, tagged or copied, but staying in the folder.
    case changes
}

extension FilePlan {
    /// Nil when nothing would happen without asking the user first.
    /// Lectures and assignments of one course count as the same place.
    public func tidyKind(places: [URL]) -> TidyKind? {
        switch outcome {
        case .held(_, .suggestsFolder(let folder, isNew: true)): return .newFolder(folder)
        case .planned(_, let steps) where !steps.isEmpty:
            if steps.contains(where: { if case .moveToTrash = $0 { true } else { false } }) { return .trash }
            for case .move(_, let target) in steps.reversed() {
                return .folder(Self.topic(of: target.deletingLastPathComponent(), places: places))
            }
            return .changes
        default: return nil
        }
    }

    private static func topic(of folder: URL, places: [URL]) -> URL {
        let parent = folder.deletingLastPathComponent()
        let path = parent.standardizedFileURL.pathComponents
        let isInsidePlace = places.map(\.standardizedFileURL.pathComponents).contains {
            path.count > $0.count && path.starts(with: $0)
        }
        return isInsidePlace && FilingType.of(folder.lastPathComponent) != nil ? parent : folder
    }
}

extension FileInfo {
    /// Files that are alike enough to get the same answer, such as all screenshots.
    public enum Likeness: Sendable, Hashable {
        case screenshots
        case type(String)
    }

    public var likeness: Likeness? {
        if isScreenshot || kind == .image && baseName.foldedForMatching.hasPrefix("screenshot") { return .screenshots }
        return fileExtension.isEmpty ? nil : .type(fileExtension)
    }

    /// Most installers are used once, soon after the download.
    public func isOldInstaller(now: Date = .now) -> Bool {
        kind == .installer && now.timeIntervalSince(added) > 14 * 86_400
    }
}

extension FilingSystem {
    /// Whether the folders are clearly sorted by semester or by kind of file, not only by topic.
    public var isClear: Bool { isComplete && (levels.contains(.period) || levels.contains(.type)) }
}
