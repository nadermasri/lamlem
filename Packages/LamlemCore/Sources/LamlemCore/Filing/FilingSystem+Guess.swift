import Foundation

extension FilingSystem {
    /// A first guess from the folder names, for the user to correct.
    public static func guess(root: URL, tree: FolderTree) -> FilingSystem {
        var levels: [Level] = []
        for depth in 0..<FolderTree.maxDepth {
            let names = tree.names(at: depth)
            guard !names.isEmpty else { break }
            func most(_ test: (String) -> Bool) -> Bool { names.count(where: test) * 2 >= names.count }
            if most(isPeriod) {
                levels.append(.period)
            } else if most({ FilingType.of($0) != nil }) {
                levels.append(.type)
                break
            } else if levels.contains(.subject) {
                break
            } else {
                levels.append(.subject)
            }
        }
        let periods = levels.firstIndex(of: .period).map(tree.names(at:)) ?? []
        return FilingSystem(root: root, levels: levels, currentPeriod: newest(of: periods))
    }

    /// The names that stand for semesters or years, if there is such a level.
    public func periods(in tree: FolderTree) -> [String] {
        levels.firstIndex(of: .period).map(tree.names(at:)) ?? []
    }

    /// By year, then season. In a school year such as 2026-2027, fall comes before spring.
    public static func newest(of periods: [String]) -> String? {
        func key(_ name: String) -> (Int, Int) {
            let years = name.matches(of: /(19|20)\d\d/).compactMap { Int($0.output.0) }
            let isSchoolYear = name.contains(/(19|20)\d\d\s*[-\/–]\s*\d{2,4}/)
            let text = FilingText(name)
            let seasons = [["winter", "hiver"], ["spring", "printemps"], ["summer", "ete"], ["fall", "autumn", "automne"]]
            let season = seasons.firstIndex { $0.contains { text.containsWord($0, allowingPlural: false) } } ?? -1
            return (years.first ?? 0, isSchoolYear && season == 3 ? -1 : season)
        }
        // The names are in number order, so on a tie the later one is newer.
        return periods.reduce(nil) { best, next in best.map { key(next) >= key($0) ? next : $0 } ?? next }
    }

    private static func isPeriod(_ name: String) -> Bool {
        let words = ["semester", "sem", "term", "trimester", "quarter", "year", "fall", "autumn", "winter", "spring", "summer",
                     "semestre", "trimestre", "annee", "automne", "hiver", "printemps", "ete", "فصل", "سنة"]
        let text = FilingText(name)
        if words.contains(where: { text.containsWord($0, allowingPlural: false) }) { return true }
        // A plain year such as 2026 or 2026-2027, or S1.
        return name.wholeMatch(of: /(19|20)\d\d(\s*[-\/–]\s*\d{2,4})?/) != nil || name.wholeMatch(of: /[Ss]\d{1,2}/) != nil
    }
}
