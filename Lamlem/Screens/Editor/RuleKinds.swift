import Foundation
import LamlemCore
import SwiftUI

/// The entries of the Add condition menu.
enum ConditionKind: CaseIterable, Identifiable {
    case kind, fileExtension, nameContains, nameMatches, olderThan, newerThan, largerThan, smallerThan
    case sourceDomain, sourceURL, screenshot, pdfText, documentType

    var id: Self { self }

    var label: LocalizedStringKey {
        switch self {
        case .kind: "Kind"
        case .fileExtension: "Extension"
        case .nameContains: "Name contains"
        case .nameMatches: "Name matches pattern"
        case .olderThan: "Older than"
        case .newerThan: "Newer than"
        case .largerThan: "Larger than"
        case .smallerThan: "Smaller than"
        case .sourceDomain: "From website"
        case .sourceURL: "Source link contains"
        case .screenshot: "Is a screenshot"
        case .pdfText: "PDF text contains"
        case .documentType: "Document type, read by Apple Intelligence"
        }
    }

    var starting: Condition {
        switch self {
        case .kind: .kind(.pdf)
        case .fileExtension: .fileExtension([])
        case .nameContains: .nameContains("")
        case .nameMatches: .nameMatches("")
        case .olderThan: .olderThan(days: 30, since: .added)
        case .newerThan: .newerThan(days: 7, since: .added)
        case .largerThan: .largerThan(bytes: 100_000_000)
        case .smallerThan: .smallerThan(bytes: 1_000_000)
        case .sourceDomain: .sourceDomain("")
        case .sourceURL: .sourceURLContains("")
        case .screenshot: .isScreenshot
        case .pdfText: .pdfTextContains("")
        case .documentType: .documentType(.invoice)
        }
    }
}

enum ActionKind: CaseIterable, Identifiable {
    case move, copy, rename, tags, trash

    var id: Self { self }

    var label: LocalizedStringKey {
        switch self {
        case .move: "Move to folder"
        case .copy: "Copy to folder"
        case .rename: "Rename"
        case .tags: "Add tags"
        case .trash: "Move to Trash"
        }
    }

    func starting(base: URL) -> LamlemCore.Action {
        switch self {
        case .move: .move(to: base)
        case .copy: .copy(to: base)
        case .rename: .rename(template: "{date} {name}")
        case .tags: .addTags([])
        case .trash: .moveToTrash
        }
    }
}
