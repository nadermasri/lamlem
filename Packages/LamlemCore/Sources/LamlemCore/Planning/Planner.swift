import Foundation

/// Works out what rules would do. It never changes anything on disk, so a plan is a dry run.
public struct Planner: Sendable {
    let classifier: (any DocumentClassifying)?
    private let now: Date
    let timeZone: TimeZone
    let allowed: AllowedFolders
    let folders = FolderIndex()

    public init(classifier: (any DocumentClassifying)? = nil, now: Date = .now, timeZone: TimeZone = .current,
                allowed: AllowedFolders = .all) {
        self.classifier = classifier
        self.now = now
        self.timeZone = timeZone
        self.allowed = allowed
    }

    public func plan(folder: URL, rules: [Rule]) async throws -> [FilePlan] {
        try await plan(files: FileInspector.files(in: folder), rules: rules)
    }

    public func plan(files: [URL], rules: [Rule]) async throws -> [FilePlan] {
        var reservations = Reservations()
        var plans: [FilePlan] = []
        for url in files {
            try Task.checkCancellation()
            guard let file = FileInspector.inspect(url) else { continue }
            plans.append(await plan(file: file, rules: rules, reservations: &reservations))
        }
        return plans
    }

    /// The first enabled rule that matches wins. A rule that cannot decide holds the file,
    /// so a broader rule further down never moves it by mistake.
    public func plan(file: FileInfo, rules: [Rule], reservations: inout Reservations) async -> FilePlan {
        let identity = FileIdentity.of(file.url)
        let content = FileContent(file: file, classifier: classifier)
        let evaluator = ConditionEvaluator(file: file, content: content, now: now)

        for rule in rules where rule.isEnabled {
            do throws(HoldError) {
                guard try await evaluator.matches(rule) else { continue }
                var claimed = reservations
                let builder = StepBuilder(file: file, content: content, timeZone: timeZone, allowed: allowed,
                                          folders: folders)
                let steps = try await builder.steps(for: rule.actions, reservations: &claimed)
                reservations = claimed
                return FilePlan(file: file.url, identity: identity, outcome: .planned(ruleID: rule.id, steps: steps))
            } catch {
                // Not about any of the user's courses, so the other rules may have it.
                if error.reason == .noPlace { continue }
                return FilePlan(file: file.url, identity: identity, outcome: .held(ruleID: rule.id, reason: error.reason))
            }
        }
        return FilePlan(file: file.url, identity: identity, outcome: .noMatch)
    }
}
