import Foundation

public enum Action: Codable, Sendable, Equatable {
    case move(to: URL)
    case copy(to: URL)
    /// Tokens: {name} {date} {vendor} {counter}. The extension is kept.
    case rename(template: String)
    case addTags([String])
    case moveToTrash
    /// Picks the folder that fits inside the user's own folders.
    case file(FilingSystem)
    /// Picks a folder by looking at what is in the file.
    case sortByContent(SmartSorting)
    /// Suggests a person's folder for photos of them.
    case sortByPerson(PeopleSorting)
}
