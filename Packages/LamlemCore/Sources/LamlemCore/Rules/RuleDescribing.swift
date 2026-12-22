import Foundation

/// Turns a sentence into a rule. An AI version can replace the parser behind this.
public protocol RuleDescribing: Sendable {
    /// Nil when nothing in the text was understood. The result may be incomplete.
    func rule(from text: String) async -> Rule?
}
