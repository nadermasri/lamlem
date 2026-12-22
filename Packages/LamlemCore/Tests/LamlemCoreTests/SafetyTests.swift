import Foundation
import Testing
@testable import LamlemCore

@Suite struct SafetyTests {
    @Test func endlessPatternsAreStopped() throws {
        let name = String(repeating: "a", count: 60) + "!"
        let start = ContinuousClock.now
        #expect(throws: NamePattern.TookTooLong.self) { try NamePattern("^(a|aa)+$")?.matches(name) }
        #expect(ContinuousClock.now - start < .seconds(5))
        #expect(try NamePattern("^INV-\\d+$")?.matches("inv-42") == true)
        #expect(NamePattern("(") == nil)
    }

    @Test func namesCannotEscapeOrDisguiseThemselves() {
        #expect(FileNaming.sanitize("../../etc/passwd") == "-..-etc-passwd")
        #expect(FileNaming.sanitize("invoice\u{202E}fdp") == "invoicefdp")
        #expect(FileNaming.sanitize("a\u{0}b\nc") == "a-b-c")
    }

    @Test func downloadWarningsSurviveMovesAndCopies() async throws {
        let setup = try Setup()
        let file = try setup.add("tool.txt")
        let mark = Data("0081;00000000;Safari;".utf8)
        #expect(mark.withUnsafeBytes {
            setxattr(file.path, "com.apple.quarantine", $0.baseAddress, $0.count, 0, 0)
        } == 0)
        let copies = setup.temp.url.appending(path: "Copies")
        _ = try await setup.run([.copy(to: copies), .rename(template: "{name} x"), .move(to: setup.docs)])
        for url in [copies.appending(path: "tool.txt"), setup.docs.appending(path: "tool x.txt")] {
            #expect(getxattr(url.path, "com.apple.quarantine", nil, 0, 0, 0) > 0)
        }
    }
}
