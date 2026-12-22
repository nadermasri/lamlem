import Foundation

/// Files that are where the app last put them, by a rule or by an undo.
/// They are not new, so sorting them again could undo the user's undo or pass files back and forth.
public struct PlacedFiles: Sendable {
    private var identities: [String: FileIdentity] = [:]

    /// Leave out undone changes when the user asks for sorting, since those files are fair game again.
    public init(records: [ActionRecord], includingUndone: Bool = true) {
        for record in records {
            switch record.status {
            case .done:
                if let url = record.destination { identities[url.standardizedFileURL.path] = record.identity }
            case .undone(let restoration):
                guard let url = restoration.url else { continue }
                identities[url.standardizedFileURL.path] = includingUndone ? restoration.identity : nil
            case .started, .failed, .undoing: break
            }
        }
    }

    public func contains(_ url: URL) -> Bool {
        guard let placed = identities[url.standardizedFileURL.path], let current = FileIdentity.of(url)
        else { return false }
        return current.isSameFile(as: placed)
    }
}
