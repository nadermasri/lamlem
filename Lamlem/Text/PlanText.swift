import Foundation
import LamlemCore

extension PlannedStep {
    func phrase(base: URL) -> String {
        switch self {
        case .move(_, let url):
            LamlemCore.Action.move(to: url.deletingLastPathComponent()).phrase(base: base)
        case .copy(_, let url):
            LamlemCore.Action.copy(to: url.deletingLastPathComponent()).phrase(base: base)
        case .rename(_, let url): LamlemCore.Action.rename(template: url.lastPathComponent).phrase(base: base)
        case .addTags(let tags, _): LamlemCore.Action.addTags(tags).phrase(base: base)
        case .moveToTrash: LamlemCore.Action.moveToTrash.phrase(base: base)
        }
    }
}

extension HoldReason {
    var note: String {
        switch self {
        case .folderNotAllowed(let folder):
            String(localized: "Waiting: Lamlem has no access to “\(folder.lastPathComponent)” yet.")
        case .intelligenceUnavailable:
            String(localized: "Left alone: Apple Intelligence is needed to read this document.")
        case .unreadableDocument: String(localized: "Left alone: this PDF could not be read.")
        case .missingValue: String(localized: "Left alone: no company name was found for {vendor}.")
        case .invalidRule: String(localized: "Left alone: the rule is not complete.")
        }
    }
}

extension RuleProblem {
    var note: String {
        switch self {
        case .noName: String(localized: "Give the rule a name.")
        case .noConditions: String(localized: "Add at least one condition.")
        case .noActions: String(localized: "Add at least one action.")
        case .emptyCondition: String(localized: "Fill in every condition.")
        case .emptyAction: String(localized: "Fill in every action.")
        case .invalidPattern: String(localized: "The name pattern is not a valid regular expression.")
        case .invalidTemplate: String(localized: "The new name can use {name}, {date}, {vendor} and {counter}.")
        case .trashMustBeLast: String(localized: "Move to Trash has to be the last action.")
        }
    }
}
