import Foundation

/// The word that most file names share, if a rule on that word would pick exactly those files.
enum NameWords {
    /// Words that say nothing about what a file is.
    private static let ignored: Set<String> = Set([
        "copy", "final", "file", "files", "document", "documents", "untitled", "image", "images", "photo",
        "photos", "picture", "video", "movie", "audio", "scan", "scanned", "download", "downloads", "draft",
        "version", "page", "pages", "with", "from", "this", "that", "your", "screenshot", "screen", "shot",
        "recording", "export", "output", "sample", "temp", "edited", "part",
        "copie", "fichier", "titre", "sans", "capture", "ecran", "enregistrement", "numerisation", "pour", "avec", "dans",
        "نسخة", "ملف", "صورة", "لقطة", "شاشة", "مستند", "عنوان", "بدون"
    ].map(\.foldedForMatching))

    static func common(in files: [FileInfo], atLeast minimum: Int) -> (word: String, files: [FileInfo])? {
        let dates = calendarWords()
        var counts: [String: Int] = [:]
        let names = files.map { file in
            let words = Set(self.words(in: file.baseName).map(\.foldedForMatching))
            for word in words where !ignored.contains(word) && !dates.contains(word) { counts[word, default: 0] += 1 }
            return (file: file, words: words)
        }
        // Half is enough at first, since "Lecture" also stands for files named "Lectures".
        let candidates = counts.filter { $0.value * 2 >= minimum }
            .sorted { ($1.value, $1.key.count, $0.key) < ($0.value, $0.key.count, $1.key) }
            .prefix(40)
        let results = candidates.compactMap { word, _ -> (word: String, files: [FileInfo])? in
            let matching = names.filter { $0.file.baseName.localizedStandardContains(word) }
            // "port" would also catch "report", so it makes a poor rule.
            guard matching.count >= minimum, matching.allSatisfy({ $0.words.contains { $0.hasPrefix(word) } }) else { return nil }
            return (spelling(of: word, in: matching.map(\.file)), matching.map(\.file))
        }
        return results.reduce(nil) { best, next in
            guard let best else { return next }
            return next.files.count > best.files.count ? next : best
        }
    }

    /// Short words and codes with digits are left out.
    private static func words(in name: String) -> [String] {
        let parts: [Substring] = name.split { !$0.isLetter && !$0.isNumber }
        return parts.filter { $0.count >= 4 && $0.allSatisfy(\.isLetter) }.map(String.init)
    }

    private static func spelling(of word: String, in files: [FileInfo]) -> String {
        let spellings = files.flatMap { words(in: $0.baseName) }.filter { $0.foldedForMatching == word }
        let counts = Dictionary(grouping: spellings, by: \.self).mapValues(\.count)
        let best = counts.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key ?? word
        guard best == best.lowercased() else { return best }
        return best.prefix(1).uppercased() + best.dropFirst()
    }

    private static func calendarWords() -> Set<String> {
        let words = ["en", "fr", "ar"].flatMap { language in
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = Locale(identifier: language)
            return calendar.monthSymbols + calendar.standaloneMonthSymbols + calendar.shortMonthSymbols + calendar.weekdaySymbols
        }
        return Set(words.map(\.foldedForMatching))
    }
}
