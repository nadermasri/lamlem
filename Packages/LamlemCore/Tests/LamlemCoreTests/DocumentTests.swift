import Foundation
import Testing
@testable import LamlemCore
@testable import LamlemIntelligence

private let invoiceText = """
INVOICE No. 0042
Northwind Traders Ltd
Date: 2026-12-18
Amount due: 420.00 USD. Please pay within 30 days.
"""

private func invoiceRule(_ actions: [Action] = [.addTags(["Invoice"])]) -> Rule {
    Rule(name: "invoices", conditions: [.documentType(.invoice)], actions: actions)
}

@Suite struct DocumentTests {
    @Test func readsTextAndScannedPages() throws {
        let temp = try TempFolder()
        let typed = try temp.pdf("typed.pdf", text: invoiceText)
        let scanned = try temp.pdf("scan.pdf", text: invoiceText, scanned: true)
        #expect(try PDFTextExtractor.text(of: typed).contains("Northwind"))
        #expect(try PDFTextExtractor.text(of: scanned).contains("Northwind"))
    }

    @Test func textConditionSearchesInsideThePDF() async throws {
        let temp = try TempFolder()
        try temp.pdf("x.pdf", text: invoiceText)
        let rule = Rule(name: "r", conditions: [.pdfTextContains("amount due")], actions: [.addTags(["a"])])
        let plan = try #require(try await Planner().plan(folder: temp.url, rules: [rule]).first)
        #expect(!plan.steps.isEmpty)
    }

    @Test func vendorAndDateNameTheFile() async throws {
        let temp = try TempFolder()
        try temp.pdf("scan0001.pdf", text: invoiceText)
        let date = Date(timeIntervalSince1970: 1_797_595_200)
        let classifier = FakeClassifier(insight: .init(type: .invoice, vendor: "Northwind", date: date))

        let plans = try await Planner(classifier: classifier, timeZone: utc)
            .plan(folder: temp.url, rules: [invoiceRule([.rename(template: "{date} {vendor}")])])

        guard case .rename(_, let to) = plans.first?.steps.first else { Issue.record("no rename"); return }
        #expect(to.lastPathComponent == "2026-12-18 Northwind.pdf")
    }

    @Test func missingVendorLeavesTheFileAlone() async throws {
        let temp = try TempFolder()
        try temp.pdf("a.pdf", text: invoiceText)
        let classifier = FakeClassifier(insight: .init(type: .invoice))
        let plans = try await Planner(classifier: classifier)
            .plan(folder: temp.url, rules: [invoiceRule([.rename(template: "{vendor}")])])
        #expect(plans.first?.holdReason == .missingValue(token: "vendor"))
    }

    @Test(arguments: [nil, FailingClassifier()] as [(any DocumentClassifying)?])
    func withoutIntelligenceABroaderRuleDoesNotTakeTheFile(classifier: (any DocumentClassifying)?) async throws {
        let temp = try TempFolder()
        try temp.pdf("a.pdf", text: invoiceText)
        let catchAll = Rule(name: "all", conditions: [.kind(.pdf)], actions: [.moveToTrash])
        let plans = try await Planner(classifier: classifier)
            .plan(folder: temp.url, rules: [invoiceRule(), catchAll])
        #expect(plans.first?.holdReason == .intelligenceUnavailable)
    }

    @Test func damagedPDFIsHeld() async throws {
        let temp = try TempFolder()
        try temp.file("broken.pdf")
        let plans = try await Planner(classifier: FakeClassifier()).plan(folder: temp.url, rules: [invoiceRule()])
        #expect(plans.first?.holdReason == .unreadableDocument)
    }

    @Test func madeUpDetailsAreRejected() {
        #expect(InsightVerifier.vendor("Northwind Traders Ltd", in: invoiceText) != nil)
        #expect(InsightVerifier.vendor("Contoso", in: invoiceText) == nil)
        #expect(InsightVerifier.date("2026-12-18", in: invoiceText) != nil)
        #expect(InsightVerifier.date("2019-01-01", in: invoiceText) == nil)
        #expect(InsightVerifier.date("2026-13-40", in: invoiceText) == nil)
    }
}

/// Runs the real model, so it is skipped on Macs without Apple Intelligence.
@Suite(.enabled(if: Intelligence.status == .available), .serialized)
struct OnDeviceModelTests {
    struct Sample: Sendable {
        let type: DocumentType
        let text: String
    }

    static let samples = [
        Sample(type: .invoice, text: invoiceText),
        Sample(type: .receipt, text: """
        Blue Door Cafe. Receipt. Paid by Visa. 2 coffees 7.00. 1 sandwich 6.50. Total paid 13.50. \
        Thank you for your visit, 2026-11-02.
        """),
        Sample(type: .lectureSlides, text: """
        CS 201 Data Structures. Lecture 7: Binary Search Trees. Today's outline: insertion, deletion, \
        balancing. Next week: heaps. Office hours Tuesday.
        """),
        Sample(type: .resume, text: """
        Sam Rivera. Curriculum vitae. Experience: Software developer at Contoso, 2022 to 2026. \
        Education: BSc Computer Science. Skills: Swift, SQL.
        """),
        Sample(type: .invoice, text: """
        Facture n° 17. Électricité du Nord. Date : 2026-10-04. Montant à payer : 89,00 €. \
        À régler avant le 30 octobre.
        """),
        Sample(type: .invoice, text: "فاتورة رقم ١٢\nشركة الأرز للتجارة\nالمبلغ المستحق: ٢٥٠ دولار")
    ]

    @Test(arguments: samples)
    func recognizes(sample: Sample) async throws {
        let classifier = try #require(Intelligence.makeClassifier())
        let insight = try await classifier.classify(text: sample.text)
        #expect(insight.type == sample.type)
    }
}
