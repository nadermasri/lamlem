import Foundation

/// Ready-made rules that can be added to a folder in one step.
public enum StarterPack: String, CaseIterable, Codable, Sendable, Identifiable {
    // The order matters: a screenshot is also an image, so its rules have to come before the media rules.
    case invoices, screenshots, installers, student, media

    public enum RuleName: CaseIterable, Sendable {
        case invoices, receipts, screenshots, oldInstallers, archives
        case lectures, assignments, papers, photos, videos
    }

    public var id: Self { self }

    /// Without document reading, documents are recognized by words in their names instead.
    public func rules(in base: URL, canReadDocuments: Bool, name: (RuleName) -> String) -> [Rule] {
        func rule(_ key: RuleName, _ conditions: [Condition], _ actions: [Action]) -> Rule {
            Rule(name: name(key), conditions: conditions, actions: actions, pack: self)
        }
        func pdf(_ type: DocumentType, _ word: String) -> [Condition] {
            [.kind(.pdf), canReadDocuments ? .documentType(type) : .nameContains(word)]
        }
        func move(_ path: String) -> Action {
            .move(to: path.split(separator: "/").reduce(base) {
                $0.appending(path: $1, directoryHint: .isDirectory)
            })
        }

        return switch self {
        case .invoices: [
            rule(.invoices, pdf(.invoice, "invoice"), [.rename(template: "{date} {name}"), move("Documents/Invoices")]),
            rule(.receipts, pdf(.receipt, "receipt"), [.rename(template: "{date} {name}"), move("Documents/Receipts")])
        ]
        case .screenshots: [
            rule(.screenshots, [.isScreenshot], [move("Pictures/Screenshots")])
        ]
        case .installers: [
            rule(.oldInstallers, [.kind(.installer), .olderThan(days: 14, since: .added)], [.moveToTrash]),
            rule(.archives, [.kind(.archive)], [move("Documents/Archives")])
        ]
        case .student: [
            rule(.lectures, pdf(.lectureSlides, "lecture"), [move("Documents/Study/Lectures")]),
            rule(.assignments, pdf(.assignment, "assignment"), [move("Documents/Study/Assignments")]),
            rule(.papers, pdf(.researchPaper, "paper"), [move("Documents/Study/Papers")])
        ]
        case .media: [
            rule(.photos, [.kind(.image)], [move("Pictures/Photos")]),
            rule(.videos, [.kind(.video)], [move("Movies/Videos")])
        ]
        }
    }

    /// Existing rules keep their order and win, except that a pack goes ahead of packs listed after it.
    public static func adding(_ new: [Rule], to rules: [Rule]) -> [Rule] {
        func rank(_ rule: Rule) -> Int? { rule.pack.flatMap { allCases.firstIndex(of: $0) } }
        guard let newRank = new.first.flatMap(rank),
              let index = rules.firstIndex(where: { (rank($0) ?? -1) > newRank })
        else { return rules + new }
        return rules[..<index] + new + rules[index...]
    }
}
