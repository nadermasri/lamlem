import Foundation

/// What stops a rule from being saved.
public enum RuleProblem: Sendable, Equatable {
    case noName, noConditions, noActions
    case emptyCondition, emptyAction
    case invalidPattern, invalidTemplate
    case trashMustBeLast
}

extension Rule {
    public var problem: RuleProblem? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return .noName }
        if conditions.isEmpty { return .noConditions }
        if actions.isEmpty { return .noActions }
        for condition in conditions {
            if let problem = condition.problem { return problem }
        }
        for action in actions {
            if let problem = action.problem { return problem }
        }
        if let trash = actions.firstIndex(of: .moveToTrash), trash != actions.count - 1 {
            return .trashMustBeLast
        }
        return nil
    }

    /// Trims typed values and drops empty list entries, such as after a trailing comma.
    public var tidied: Rule {
        var rule = self
        rule.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        rule.conditions = conditions.map { condition in
            switch condition {
            case .fileExtension(let list):
                .fileExtension(clean(list).map { $0.trimmingCharacters(in: ["."]) }.filter { !$0.isEmpty })
            case .sourceDomain(let domain): .sourceDomain(domain.trimmingCharacters(in: .whitespaces))
            default: condition
            }
        }
        rule.actions = actions.map { action in
            if case .addTags(let tags) = action { .addTags(clean(tags)) } else { action }
        }
        return rule
    }

    private func clean(_ list: [String]) -> [String] {
        list.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}

private extension Condition {
    var problem: RuleProblem? {
        switch self {
        case .fileExtension(let list): list.isEmpty ? .emptyCondition : nil
        case .nameContains(let text), .sourceDomain(let text), .sourceURLContains(let text),
             .pdfTextContains(let text): text.isEmpty ? .emptyCondition : nil
        case .nameMatches(let pattern):
            pattern.isEmpty ? .emptyCondition : NamePattern(pattern) == nil ? .invalidPattern : nil
        case .kind, .olderThan, .newerThan, .largerThan, .smallerThan, .isScreenshot, .documentType: nil
        }
    }
}

private extension Action {
    var problem: RuleProblem? {
        switch self {
        case .rename(let template): RenameTemplate(template: template).isValid ? nil : .invalidTemplate
        case .addTags(let tags): tags.isEmpty ? .emptyAction : nil
        case .file(let system): system.isComplete ? nil : .emptyAction
        case .sortByContent(let sorting): sorting.roots.isEmpty ? .emptyAction : nil
        case .move, .copy, .moveToTrash, .sortByPerson: nil
        }
    }
}
