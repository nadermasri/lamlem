import Foundation
import Testing
@testable import LamlemCore

private let values = RenameTemplate.Values(
    name: "scan", date: Date(timeIntervalSince1970: 1_797_552_000), vendor: "A/B: Ltd", counter: 1)

@Suite struct RenameTests {
    @Test func fillsTokensAndSanitizes() throws {
        let template = RenameTemplate(template: "{date} {vendor} {name} {counter}", timeZone: utc)
        #expect(try template.render(values) == "2026-12-18 A-B- Ltd scan 1")
    }

    @Test func bracesInValuesAreNotExpanded() throws {
        var odd = values
        odd.name = "{vendor}"
        #expect(try RenameTemplate(template: "{name}").render(odd) == "{vendor}")
    }

    @Test func unknownTokensAreInvalid() {
        #expect(!RenameTemplate(template: "{title}").isValid)
        #expect(!RenameTemplate(template: "").isValid)
    }

    @Test func cannotEscapeTheFolderOrHideTheFile() {
        #expect(FileNaming.sanitize("../../etc") == "-..-etc")
        #expect(FileNaming.sanitize(".secret") == "secret")
        #expect(FileNaming.sanitize(String(repeating: "é", count: 300)).utf8.count <= 200)
    }
}
