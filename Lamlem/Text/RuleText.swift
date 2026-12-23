import Foundation
import LamlemCore

/// Rules in plain language. Phrases start in lower case so they can be joined into a sentence.
extension Rule {
    func summary(base: URL) -> String {
        let when = matchMode == .all
            ? conditions.map(\.phrase).formatted(.list(type: .and))
            : conditions.map(\.phrase).formatted(.list(type: .or))
        let then = actions.map { $0.phrase(base: base) }.formatted(.list(type: .and))
        return String(localized: "If \(when), \(then).")
    }
}

extension String {
    var startingUppercase: String { prefix(1).localizedUppercase + dropFirst() }
}

extension Condition {
    var phrase: String {
        switch self {
        case .fileExtension(let list): String(localized: "the extension is \(list.joined(separator: ", "))")
        case .kind(let kind): String(localized: "the kind is \(kind.label)")
        case .nameContains(let text): String(localized: "the name contains “\(text)”")
        case .nameMatches(let pattern): String(localized: "the name matches \(pattern)")
        case .olderThan(let days, let field): field.olderPhrase(days)
        case .newerThan(let days, let field): field.newerPhrase(days)
        case .largerThan(let bytes): String(localized: "it is larger than \(bytes.formatted(.byteCount(style: .file)))")
        case .smallerThan(let bytes): String(localized: "it is smaller than \(bytes.formatted(.byteCount(style: .file)))")
        case .sourceDomain(let domain): String(localized: "it came from \(domain)")
        case .sourceURLContains(let text): String(localized: "the source link contains “\(text)”")
        case .isScreenshot: String(localized: "it is a screenshot")
        case .pdfTextContains(let text): String(localized: "the PDF text contains “\(text)”")
        case .documentType(let type): String(localized: "the document type is \(type.label)")
        }
    }

    var symbol: String {
        switch self {
        case .fileExtension, .kind: "doc"
        case .nameContains, .nameMatches: "textformat"
        case .olderThan, .newerThan: "calendar"
        case .largerThan, .smallerThan: "scalemass"
        case .sourceDomain, .sourceURLContains: "globe"
        case .isScreenshot: "camera.viewfinder"
        case .pdfTextContains: "text.magnifyingglass"
        case .documentType: "sparkles"
        }
    }
}

extension LamlemCore.Action {
    func phrase(base: URL) -> String {
        switch self {
        case .move(let url): String(localized: "move to \(Destination.path(of: url, in: base))")
        case .copy(let url): String(localized: "copy to \(Destination.path(of: url, in: base))")
        // Isolated so the tokens keep their order in right-to-left text.
        case .rename(let template): String(localized: "rename to \("\u{2066}\(template)\u{2069}")")
        case .addTags(let tags): String(localized: "tag with \(tags.joined(separator: ", "))")
        case .moveToTrash: String(localized: "move to the Trash")
        case .file(let system): String(localized: "file into the right folder in \(Destination.path(of: system.root, in: base))")
        case .sortByPerson(let sorting):
            String(localized: "suggest a person’s folder in \(Destination.path(of: sorting.root, in: base))")
        case .sortByContent(let sorting):
            String(localized: "look inside and pick a folder in \(sorting.roots.map { Destination.path(of: $0, in: base) }.formatted(.list(type: .or)))")
        }
    }

    var symbol: String {
        switch self {
        case .sortByContent: "sparkles"
        case .sortByPerson: "person.crop.square"
        case .move: "folder"
        case .copy: "doc.on.doc"
        case .rename: "pencil"
        case .addTags: "tag"
        case .moveToTrash: "trash"
        case .file: "folder.badge.gearshape"
        }
    }
}

extension DateField {
    fileprivate func olderPhrase(_ days: Int) -> String {
        switch self {
        case .added: String(localized: "it was added more than \(days) days ago")
        case .created: String(localized: "it was created more than \(days) days ago")
        case .modified: String(localized: "it was changed more than \(days) days ago")
        }
    }

    fileprivate func newerPhrase(_ days: Int) -> String {
        switch self {
        case .added: String(localized: "it was added in the last \(days) days")
        case .created: String(localized: "it was created in the last \(days) days")
        case .modified: String(localized: "it was changed in the last \(days) days")
        }
    }

    var label: String {
        switch self {
        case .added: String(localized: "Since added")
        case .created: String(localized: "Since created")
        case .modified: String(localized: "Since last changed")
        }
    }
}

extension FileKind {
    var label: String {
        switch self {
        case .pdf: String(localized: "PDF")
        case .image: String(localized: "image")
        case .video: String(localized: "video")
        case .audio: String(localized: "audio")
        case .archive: String(localized: "archive")
        case .installer: String(localized: "installer")
        case .document: String(localized: "text document")
        case .spreadsheet: String(localized: "spreadsheet")
        case .presentation: String(localized: "presentation")
        case .other: String(localized: "other")
        }
    }
}

extension DocumentType {
    var label: String {
        switch self {
        case .invoice: String(localized: "invoice")
        case .receipt: String(localized: "receipt")
        case .bankStatement: String(localized: "bank statement")
        case .contract: String(localized: "contract")
        case .resume: String(localized: "resume")
        case .lectureSlides: String(localized: "lecture slides")
        case .assignment: String(localized: "assignment")
        case .researchPaper: String(localized: "research paper")
        case .other: String(localized: "other")
        }
    }
}
