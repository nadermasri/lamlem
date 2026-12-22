import Foundation

public enum ActivityCounts {
    /// Files each rule has sorted since a date. Several changes to one file in one run count once.
    public static func filesByRule(in records: [ActionRecord], since date: Date) -> [UUID: Int] {
        struct File: Hashable { var run: UUID, path: String }
        var origins: [File: String] = [:]
        var files: [UUID: Set<File>] = [:]
        for record in records where record.date >= date && record.status == .done {
            let source = File(run: record.runID, path: record.source.path)
            let origin = origins[source] ?? source.path
            if record.operation != .copy, let destination = record.destination {
                origins[File(run: record.runID, path: destination.path)] = origin
            }
            files[record.ruleID, default: []].insert(File(run: record.runID, path: origin))
        }
        return files.mapValues(\.count)
    }
}
