import LamlemCore
import SwiftUI

extension ActionRecord {
    var symbol: String {
        switch operation {
        case .move: "folder"
        case .copy: "doc.on.doc"
        case .rename: "pencil"
        case .addTags: "tag"
        case .moveToTrash: "trash"
        }
    }

    /// Where the file is now, as far as the log knows.
    var currentURL: URL {
        if case .undone(let restoration) = status { return restoration.url ?? source }
        return destination ?? source
    }

    var summary: LocalizedStringKey {
        switch operation {
        case .move: "Moved to \(folderName)"
        case .copy: "Copied to \(folderName)"
        case .rename: "Renamed to \(destination?.lastPathComponent ?? "")"
        case .addTags: "Tagged \(addedTags)"
        case .moveToTrash: "Moved to the Trash"
        }
    }

    private var folderName: String {
        destination?.deletingLastPathComponent().lastPathComponent ?? ""
    }

    private var addedTags: String {
        let previous = Set(previousTags ?? [])
        return (newTags ?? []).filter { !previous.contains($0) }.formatted(.list(type: .and))
    }

    /// Shown in place of the Undo button.
    func note(for problem: UndoProblem) -> LocalizedStringKey {
        switch problem {
        case .fileMissing: "This file has since been moved or deleted."
        case .fileChanged: "This file has changed or been replaced since."
        case .laterChangeFirst: "Undo the later change to this file first."
        case .folderNotAllowed(let folder): "Lamlem has no access to “\(folder.lastPathComponent)”."
        case .locationUnknown: "The Trash did not say where this file went."
        case .alreadyUndone: undoneNote
        case .failed(let failure): failure.note
        case .interrupted, .neverHappened:
            if case .failed(let failure) = status {
                failure.note
            } else {
                "Lamlem stopped before this finished. Check the file yourself."
            }
        }
    }

    private var undoneNote: LocalizedStringKey {
        // Undo picks a numbered name when the old one is taken.
        if case .undone(let restoration) = status, operation != .copy, operation != .addTags,
           let name = restoration.url?.lastPathComponent, name != source.lastPathComponent {
            return "Undone, now named \(name)"
        }
        return "Undone"
    }
}

private extension ActionFailure {
    var note: LocalizedStringKey {
        switch self {
        case .fileMissing: "Not done: the file was gone."
        case .fileChanged: "Not done: the file had changed."
        case .notPermitted: "Not done: Lamlem does not have permission."
        case .diskFull: "Not done: the disk is full."
        case .other(let message): "Not done: \(message)"
        }
    }
}
