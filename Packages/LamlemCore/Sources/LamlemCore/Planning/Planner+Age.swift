import Foundation

extension Rule {
    /// True if a file that does not match now could match by getting older.
    public var dependsOnAge: Bool {
        conditions.contains { if case .olderThan = $0 { true } else { false } }
    }
}

extension Planner {
    /// Files that some rule would take once they are old enough, with those rules.
    public func waitingForAge(_ files: [URL], rules: [Rule]) async throws -> [URL: Set<UUID>] {
        var waiting: [URL: Set<UUID>] = [:]
        let later = Planner(classifier: classifier, now: .distantFuture, timeZone: timeZone, allowed: .all)
        for rule in rules where rule.isEnabled && rule.dependsOnAge {
            for plan in try await later.plan(files: files, rules: [rule]) where plan.outcome != .noMatch {
                waiting[plan.file, default: []].insert(rule.id)
            }
        }
        return waiting
    }
}
