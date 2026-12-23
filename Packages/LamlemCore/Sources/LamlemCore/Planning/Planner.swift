import Foundation

/// Works out what rules would do. It never changes anything on disk, so a plan is a dry run.
public struct Planner: Sendable {
    let classifier: (any DocumentClassifying)?
    private let now: Date
    let timeZone: TimeZone
    let allowed: AllowedFolders
    let folders = FolderIndex()
    let smart: SmartFiler?
    let people: PeopleFinder?
    let isPreview: Bool

    public init(classifier: (any DocumentClassifying)? = nil, now: Date = .now, timeZone: TimeZone = .current,
                allowed: AllowedFolders = .all, chooser: (any FolderChoosing)? = nil,
                learned: LearnedChoices = LearnedChoices(), people: PeopleFinder? = nil, isPreview: Bool = false) {
        self.classifier = classifier
        self.now = now
        self.timeZone = timeZone
        self.allowed = allowed
        smart = chooser.map { SmartFiler(chooser: $0, learned: learned) }
        self.people = people
        self.isPreview = isPreview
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

        // A course without a clear folder is held, unless looking inside the file settles it.
        var held: FilePlan?
        for rule in rules where rule.isEnabled && (held == nil || rule.isSmart) {
            do throws(HoldError) {
                guard try await evaluator.matches(rule) else { continue }
                var claimed = reservations
                let builder = StepBuilder(file: file, content: content, timeZone: timeZone, allowed: allowed,
                                          folders: folders, smart: smart, people: people, isPreview: isPreview)
                let steps = try await builder.steps(for: rule.actions, reservations: &claimed)
                reservations = claimed
                return FilePlan(file: file.url, identity: identity, outcome: .planned(ruleID: rule.id, steps: steps),
                                about: await content.about)
            } catch {
                // Not about any of the user's courses, so the other rules may have it.
                if error.reason == .noPlace { continue }
                let plan = FilePlan(file: file.url, identity: identity, outcome: .held(ruleID: rule.id, reason: error.reason),
                                    about: await content.about)
                if case .needsFolder = error.reason {
                    held = plan
                    continue
                }
                return plan
            }
        }
        return held ?? FilePlan(file: file.url, identity: identity, outcome: .noMatch)
    }
}
