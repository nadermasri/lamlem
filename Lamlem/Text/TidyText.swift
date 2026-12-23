import Foundation
import LamlemCore

extension TidyKind {
    func title(count: Int, newName: String? = nil) -> String {
        switch self {
        case .folder(let url): String(localized: "\(count) files to “\(url.lastPathComponent)”")
        case .newFolder(let url): String(localized: "\(count) files to a new folder, “\(newName ?? url.lastPathComponent)”")
        case .copies: String(localized: "\(count) extra copies to the Trash")
        case .installers: String(localized: "\(count) old installers to the Trash")
        case .trash: String(localized: "\(count) files to the Trash")
        case .changes: String(localized: "\(count) files to rename, tag or copy")
        }
    }

    func detail(base: URL) -> String {
        switch self {
        case .folder(let url), .newFolder(let url): Destination.path(of: url.deletingLastPathComponent(), in: base)
        case .copies: String(localized: "The same file is there twice. One of each stays.")
        case .installers: String(localized: "Downloaded more than two weeks ago.")
        case .trash: String(localized: "You can get them back.")
        case .changes: String(localized: "By your own rules.")
        }
    }

    var symbol: String {
        switch self {
        case .folder: "folder"
        case .newFolder: "folder.badge.plus"
        case .copies: "doc.on.doc"
        case .installers: "shippingbox"
        case .trash: "trash"
        case .changes: "pencil"
        }
    }
}

extension Tidy.Item {
    /// Where exactly it goes, when the group's title does not say.
    func detail(in kind: TidyKind) -> String? {
        switch kind {
        case .copies: return original.map { String(localized: "Same as \($0.lastPathComponent)") }
        case .folder(let topic):
            guard case .planned(_, let steps) = plan?.outcome else { return nil }
            for case .move(_, let target) in steps.reversed() {
                let folder = target.deletingLastPathComponent()
                return folder.standardizedFileURL.path == topic.standardizedFileURL.path ? nil : folder.lastPathComponent
            }
            return nil
        default: return nil
        }
    }

    /// What Lamlem made of it, for the question.
    var note: String {
        if isLeftOut { return String(localized: "You took this one out of its group.") }
        if suggestion == nil, let about = plan?.about { return String(localized: "Looks like: \(about)") }
        guard case .held(_, let reason) = plan?.outcome else { return String(localized: "No folder fits this one yet.") }
        return reason.note
    }
}

extension FileInfo.Likeness {
    func title(count: Int) -> String {
        switch self {
        case .screenshots: String(localized: "Do the same for \(count) other screenshots")
        case .type(let ext): String(localized: "Do the same for \(count) other .\(ext) files")
        }
    }
}
