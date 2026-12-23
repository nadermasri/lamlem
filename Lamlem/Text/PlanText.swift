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

    /// Only the last two folders, for places too narrow for the whole path.
    func shortPhrase(base: URL) -> String {
        guard case .move(_, let url) = self else { return phrase(base: base) }
        let folder = url.deletingLastPathComponent()
        let isDeep = Destination.path(of: folder, in: base).split(separator: "/").count > 2
        return phrase(base: isDeep ? folder.deletingLastPathComponent().deletingLastPathComponent() : base)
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
        case .needsFolder(let subject): String(localized: "Belongs to \(subject), but which folder is not clear. Choose one.")
        case .suggestsFolder(let folder, isNew: true): String(localized: "New folder “\(folder.lastPathComponent)”?")
        case .suggestsFolder(let folder, isNew: false): String(localized: "Maybe “\(folder.pathComponents.suffix(2).joined(separator: "/"))”?")
        case .notUnderstood: String(localized: "Left alone: Lamlem could not tell what this is.")
        case .notChecked: String(localized: "Open Clean up to see this one.")
        case .suggestsPerson(let name, _): String(localized: "Maybe \(name)?")
        case .severalPeople(let names): String(localized: "Maybe \(names.formatted(.list(type: .and))). Choose a folder.")
        case .unknownPerson: String(localized: "Who is this? Choose a folder.")
        case .noPlace: String(localized: "Left alone: none of your folders fits.")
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
