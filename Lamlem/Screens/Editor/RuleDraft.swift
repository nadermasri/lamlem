import Foundation
import LamlemCore

/// A rule being edited. Each line keeps its identity while its value changes.
struct RuleDraft {
    struct Line<Value>: Identifiable {
        let id = UUID()
        var value: Value
    }

    let id: UUID
    let isEnabled: Bool
    let pack: StarterPack?
    var name: String
    var matchMode: Rule.MatchMode
    var conditions: [Line<Condition>]
    var actions: [Line<LamlemCore.Action>]

    init(_ rule: Rule) {
        id = rule.id
        isEnabled = rule.isEnabled
        pack = rule.pack
        name = rule.name
        matchMode = rule.matchMode
        conditions = rule.conditions.map { Line(value: $0) }
        actions = rule.actions.map { Line(value: $0) }
    }

    var rule: Rule {
        Rule(id: id, name: name, isEnabled: isEnabled, matchMode: matchMode,
             conditions: conditions.map(\.value), actions: actions.map(\.value), pack: pack).tidied
    }

    mutating func fill(from described: Rule) {
        name = described.name
        matchMode = described.matchMode
        conditions = described.conditions.map { Line(value: $0) }
        actions = described.actions.map { Line(value: $0) }
    }

    /// Unlike the rule's own check, this also catches a folder left empty.
    func problem(base: URL) -> RuleProblem? {
        let hasEmptyFolder = actions.contains {
            switch $0.value {
            case .move(let url), .copy(let url): url.standardizedFileURL == base.standardizedFileURL
            default: false
            }
        }
        return rule.problem ?? (hasEmptyFolder ? .emptyAction : nil)
    }
}
