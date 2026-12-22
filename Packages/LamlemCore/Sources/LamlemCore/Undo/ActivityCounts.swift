import Foundation

/// Counts files, not changes: renaming and moving one file in a run counts once.
public enum ActivityCounts {
    private struct File: Hashable {
        var run: UUID
        var path: String
    }

    public static func filesByRule(in records: [ActionRecord], since date: Date) -> [UUID: Int] {
        origins(in: records, since: date)
            .reduce(into: [UUID: Set<File>]()) { $0[$1.rule, default: []].insert($1.file) }
            .mapValues(\.count)
    }

    /// Includes files sorted by rules that have since been deleted.
    public static func files(from folder: URL, in records: [ActionRecord], since date: Date) -> Int {
        let path = folder.standardizedFileURL.path
        return Set(origins(in: records, since: date).map(\.file).filter {
            URL(fileURLWithPath: $0.path).deletingLastPathComponent().standardizedFileURL.path == path
        }).count
    }

    /// Follows each file back to where it was when its run started.
    private static func origins(in records: [ActionRecord], since date: Date) -> [(rule: UUID, file: File)] {
        var known: [File: String] = [:]
        return records.filter { $0.date >= date && $0.status == .done }.map { record in
            let source = File(run: record.runID, path: record.source.path)
            let origin = known[source] ?? source.path
            if record.operation != .copy, let destination = record.destination {
                known[File(run: record.runID, path: destination.path)] = origin
            }
            return (record.ruleID, File(run: record.runID, path: origin))
        }
    }
}
