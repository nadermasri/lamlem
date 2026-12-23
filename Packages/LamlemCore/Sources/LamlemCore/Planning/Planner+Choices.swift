import Foundation

extension Rule {
    /// Stands for changes the user picked themselves, so they are logged and undone like any other.
    public static func byHand(name: String, action: Action = .moveToTrash) -> Rule {
        Rule(id: UUID(uuidString: "00000000-0000-4000-9000-000000000001")!, name: name, conditions: [], actions: [action])
    }
}

extension Planner {
    /// What a choice for one file would do. Changes nothing.
    public func plan(_ url: URL, choosing action: Action) async -> FilePlan? {
        guard let file = FileInspector.inspect(url) else { return nil }
        var reservations = Reservations()
        let rule = Rule.byHand(name: "", action: action)
        let builder = StepBuilder(file: file, content: FileContent(file: file, classifier: nil), timeZone: timeZone,
                                  allowed: allowed, folders: folders, smart: nil, people: nil, isPreview: false)
        let outcome: FilePlan.Outcome
        do throws(HoldError) {
            outcome = .planned(ruleID: rule.id, steps: try await builder.steps(for: [action], reservations: &reservations))
        } catch {
            outcome = .held(ruleID: rule.id, reason: error.reason)
        }
        return FilePlan(file: url, identity: FileIdentity.of(url), outcome: outcome)
    }
}
