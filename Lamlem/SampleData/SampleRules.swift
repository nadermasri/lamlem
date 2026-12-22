import Foundation
import LamlemCore

/// The rules a new sample workspace starts with. Fixed ids link them to the sample activity.
struct SampleRules {
    let invoices: Rule
    let installers: Rule
    let photos: Rule
    let oldFiles: Rule
    let lectures: Rule

    init(workspace: Workspace) {
        func id(_ number: Int) -> UUID { UUID(uuidString: "00000000-0000-4000-8000-00000000000\(number)")! }
        invoices = Rule(
            id: id(1), name: String(localized: "Invoices"),
            conditions: [.kind(.pdf), .nameContains("invoice")],
            actions: [.rename(template: "{date} {name}"), .move(to: workspace.folder("Documents/Invoices"))])
        installers = Rule(
            id: id(2), name: String(localized: "Old installers"),
            conditions: [.kind(.installer), .olderThan(days: 14, since: .added)], actions: [.moveToTrash])
        photos = Rule(
            id: id(3), name: String(localized: "Photos"), isEnabled: false,
            conditions: [.kind(.image)], actions: [.move(to: workspace.folder("Pictures"))])
        oldFiles = Rule(
            id: id(4), name: String(localized: "Tidy old files"),
            conditions: [.olderThan(days: 30, since: .added)],
            actions: [.move(to: workspace.folder("Documents/Archive"))])
        lectures = Rule(
            name: String(localized: "Lectures"), conditions: [.nameContains("Lecture")],
            actions: [.move(to: workspace.folder("Documents/Lectures"))])
    }
}
