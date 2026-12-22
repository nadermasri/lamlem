import Foundation

/// How someone organizes their own folders, such as School / Semester / Course / Lectures.
public struct FilingSystem: Codable, Sendable, Equatable {
    /// What the folders at one depth stand for.
    public enum Level: String, Codable, Sendable, CaseIterable {
        case period, subject, type, other
    }

    public var root: URL
    /// One entry for each depth below the root.
    public var levels: [Level]
    /// The semester or year new files belong to. Without it, all of them are searched.
    public var currentPeriod: String?

    public init(root: URL, levels: [Level], currentPeriod: String? = nil) {
        self.root = root
        self.levels = levels
        self.currentPeriod = currentPeriod
    }

    public var isComplete: Bool { levels.contains(.subject) }
}

/// Folders below a root, as lists of names. Looks at names only and stays shallow.
public struct FolderTree: Sendable, Equatable {
    public static let maxDepth = 5
    private static let limit = 5_000
    /// Folders that tools fill, not people.
    private static let ignored: Set<String> = ["node_modules", "build", "dist", "DerivedData", "Pods", "venv", "__pycache__"]

    public var paths: [[String]]

    public init(paths: [[String]]) {
        self.paths = paths
    }

    public static func scan(_ root: URL) -> FolderTree {
        var paths: [[String]] = []
        var queue: [(url: URL, path: [String])] = [(root, [])]
        while !queue.isEmpty, paths.count < limit {
            let (url, path) = queue.removeFirst()
            let children = (try? FileManager.default.contentsOfDirectory(
                at: url, includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles])) ?? []
            for child in children.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey])
                guard values?.isDirectory == true, values?.isPackage != true, values?.isSymbolicLink != true,
                      !ignored.contains(child.lastPathComponent)
                else { continue }
                let next = path + [child.lastPathComponent]
                paths.append(next)
                if next.count < maxDepth { queue.append((child, next)) }
            }
        }
        return FolderTree(paths: Array(paths.prefix(limit)))
    }

    /// Different folder names at one depth, starting from 0.
    public func names(at depth: Int) -> [String] {
        var seen: Set<String> = []
        return paths.filter { $0.count == depth + 1 }.compactMap(\.last).filter { seen.insert($0).inserted }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
