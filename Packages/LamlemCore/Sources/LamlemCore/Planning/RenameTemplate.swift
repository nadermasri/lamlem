import Foundation

struct RenameTemplate {
    struct Values {
        var name: String
        var date: Date
        var vendor: String?
        var counter: Int
    }

    static let tokens = ["name", "date", "vendor", "counter"]

    let template: String
    var timeZone: TimeZone = .current

    var usesVendor: Bool { template.contains("{vendor}") }
    var usesDate: Bool { template.contains("{date}") }
    var usesCounter: Bool { template.contains("{counter}") }

    var isValid: Bool {
        let leftover = Self.tokens.reduce(template) { $0.replacingOccurrences(of: "{\($1)}", with: "") }
        return !template.isEmpty && !leftover.contains("{") && !leftover.contains("}")
    }

    /// The new name without extension. Throws when a token has no value, so no file gets a half name.
    func render(_ values: Values) throws(HoldError) -> String {
        guard isValid else { throw HoldError(reason: .invalidRule) }
        var replacements = ["name": values.name, "counter": String(values.counter)]
        replacements["date"] = isoDay(values.date)
        if usesVendor {
            let vendor = FileNaming.sanitize(values.vendor ?? "")
            guard !vendor.isEmpty else { throw HoldError(reason: .missingValue(token: "vendor")) }
            replacements["vendor"] = vendor
        }

        // A single pass, so braces inside a file name or vendor are never expanded.
        var result = ""
        var rest = Substring(template)
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            result += rest[..<open]
            result += replacements[String(rest[rest.index(after: open)..<close])] ?? ""
            rest = rest[rest.index(after: close)...]
        }
        result = FileNaming.sanitize(result + rest)
        guard !result.isEmpty else { throw HoldError(reason: .invalidRule) }
        return result
    }

    /// Always Gregorian with Western digits, so names sort the same in every language.
    private func isoDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
