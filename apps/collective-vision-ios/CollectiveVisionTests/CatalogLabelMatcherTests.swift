import Testing
@testable import CollectiveVision

struct CatalogLabelMatcherTests {
    let milk = InventoryProduct(name: "Whole Milk", sku: "milk-1", location: "Dairy", quantity: 0, barcode: "123456789")
    @Test func partialWordsAndCodesDoNotMatch() {
        for line in ["Milk", "Whole", "12345", "milk-12", "1 bottle", "12 pack"] {
            #expect(CatalogLabelMatcher.uniqueProduct(lines: [line], in: [milk]) == nil)
        }
    }
    @Test func exactAndAmbiguousLabels() {
        let other = InventoryProduct(name: "Oat Milk", sku: "oat-1", location: "Dairy", quantity: 0)
        let products = [milk, other]
        #expect(CatalogLabelMatcher.uniqueProduct(lines: ["WHOLE MILK"], in: products) == milk)
        #expect(CatalogLabelMatcher.uniqueProduct(lines: ["Whole Milk", "Oat Milk"], in: products) == nil)
        #expect(CatalogLabelMatcher.uniqueProduct(lines: ["Pomelo"], in: []) == nil)
        #expect(CatalogLabelMatcher.uniqueProduct(lines: ["Contact Solution"], in: SmithsWoodsCrossSeed.recognitionCatalog)?.sku == "META-TEST-CONTACT-SOLUTION-001")
    }
}
