import Foundation

/// The kinds of file people keep separate folders for, and the words they use for them.
enum FilingType: CaseIterable {
    case exams, assignments, labs, lectures, projects, notes, readings

    // Exams come first, so "exam notes" and "past papers" count as exams.
    private var words: [String] {
        switch self {
        case .exams: ["exam", "examen", "midterm", "final exam", "past paper", "quiz", "partiel", "امتحان", "اختبار"]
        case .assignments: ["assignment", "homework", "hw", "problem set", "pset", "devoir", "td", "exercise", "exercice",
                            "واجب", "تمارين"]
        case .labs: ["lab", "laboratory", "tp", "practical", "travaux pratiques", "مختبر"]
        case .lectures: ["lecture", "slide", "chapter", "cours", "chapitre", "diapo", "lec", "محاضرة", "شرائح"]
        case .projects: ["project", "projet", "مشروع"]
        case .notes: ["note", "summary", "resume de cours", "fiche", "ملخص", "ملاحظات"]
        case .readings: ["reading", "paper", "article", "book", "textbook", "livre", "lecture recommandee", "كتاب"]
        }
    }

    static func of(_ text: String) -> FilingType? {
        let text = FilingText(text)
        return allCases.first { type in type.words.contains { text.containsWord($0, allowingPlural: true) } }
    }

    static func of(_ document: DocumentType) -> FilingType? {
        switch document {
        case .lectureSlides: .lectures
        case .assignment: .assignments
        case .researchPaper: .readings
        default: nil
        }
    }
}

/// Text split into plain words, so "CS-201_Lecture3" can be compared with "CS 201".
struct FilingText {
    private let spaced: String
    private let words: [String]

    init(_ text: String) {
        var words: [String] = []
        var wasDigit: Bool?
        for character in text.foldedForMatching {
            guard character.isLetter || character.isNumber else {
                wasDigit = nil
                continue
            }
            if wasDigit == character.isNumber { words[words.count - 1].append(character) } else { words.append(String(character)) }
            wasDigit = character.isNumber
        }
        self.words = words
        spaced = " " + words.joined(separator: " ") + " "
    }

    var isEmpty: Bool { words.isEmpty }
    var length: Int { words.reduce(0) { $0 + $1.count } }

    func contains(_ other: FilingText) -> Bool { !other.isEmpty && spaced.contains(other.spaced) }

    func containsWord(_ word: String, allowingPlural: Bool) -> Bool {
        let word = FilingText(word).spaced.dropLast()
        return spaced.contains(word + " ") || (allowingPlural && (spaced.contains(word + "s ") || spaced.contains(word + "zes ")))
    }

    /// A course code such as CS 201, if there is one, and the rest of the name.
    var parts: (code: FilingText?, title: FilingText) {
        for index in words.indices.dropLast() {
            let letters = words[index], digits = words[index + 1]
            guard letters.allSatisfy(\.isLetter), (2...5).contains(letters.count),
                  digits.allSatisfy(\.isNumber), (2...4).contains(digits.count) else { continue }
            var rest = words
            rest.removeSubrange(index...(index + 1))
            return (FilingText(letters + " " + digits), FilingText(rest.joined(separator: " ")))
        }
        return (nil, self)
    }
}
