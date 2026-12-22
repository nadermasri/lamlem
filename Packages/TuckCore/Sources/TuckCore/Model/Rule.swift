import Foundation

public struct Rule: Identifiable, Codable, Sendable, Equatable {
    public enum MatchMode: String, Codable, Sendable {
        case all, any
    }

    public var id: UUID
    public var name: String
    public var isEnabled: Bool
    public var matchMode: MatchMode
    public var conditions: [Condition]
    public var actions: [Action]

    public init(
        id: UUID = UUID(),
        name: String,
        isEnabled: Bool = true,
        matchMode: MatchMode = .all,
        conditions: [Condition],
        actions: [Action]
    ) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.matchMode = matchMode
        self.conditions = conditions
        self.actions = actions
    }
}
