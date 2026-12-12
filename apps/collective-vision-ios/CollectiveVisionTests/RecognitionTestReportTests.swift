import Foundation
import Testing
@testable import CollectiveVision

@Suite("Store recognition test report")
struct RecognitionTestReportTests {
    private let catalog = SmithsWoodsCrossSeed.recognitionCatalog

    private func item(_ key: String, _ name: String, confidence: Double, seen: Int = 1) -> DetectedItem {
        DetectedItem(id: key, name: name, category: "", lowCount: nil, highCount: nil,
                     confidence: confidence, evidence: .labelRecognized, timesSeen: seen, lastUpdated: .now)
    }

    @Test func emptySessionFindsNothing() {
        let report = RecognitionTestReport(catalog: catalog, items: [])
        #expect(report.total == 40)
        #expect(report.foundCount == 0)
        #expect(report.missing.count == 40)
    }

    @Test func identifiedCatalogProductsAreTickedOff() throws {
        let contact = try #require(catalog.first { $0.sku == "META-TEST-CONTACT-SOLUTION-001" })
        let items = [
            item(RealInventoryDetector.key(for: contact), contact.name, confidence: 0.8, seen: 3),
            item("barcode:0123456789012", "Unknown barcode 0123456789012", confidence: 0.9),
        ]
        let report = RecognitionTestReport(catalog: catalog, items: items)
        #expect(report.foundCount == 1)
        #expect(report.found.first?.product.sku == contact.sku)
        #expect(report.unknownBarcodes.count == 1)
        #expect(report.otherItems.isEmpty)

        let text = report.shareText(date: Date(timeIntervalSince1970: 0), duration: 125, quality: "Medium")
        #expect(text.contains("Found 1 of 40"))
        #expect(text.contains("✓ Contact Solution — 1 bottle — label, 80%, seen 3×"))
        #expect(text.contains("0123456789012"))
        #expect(text.contains("no quantities"))
    }
}
