import Foundation
import Testing
@testable import CollectiveVision

@Suite("Tenant-bound catalog")
struct TenantBoundCatalogTests {
    private let tenantA = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
    private let tenantB = UUID(uuidString: "22222222-2222-4222-8222-222222222222")!
    private let user = UUID(uuidString: "33333333-3333-4333-8333-333333333333")!
    private let soda = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA1")!
    private let cola = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA2")!
    private let water = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA3")!
    private let cheese = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA4")!
    private let butter = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA5")!

    @Test func interruptedViewRequiresTwoNewReadings() {
        for gap in [nil, "0200000000012", "0200000000028", "20000000001"] as [String?] {
            var samples = RepeatedCode()
            let first = samples.read("0200000000011", now: 0)
            let interrupted = samples.read(gap, now: 0.5)
            let next = samples.read("0200000000011", now: 1)
            let verified = samples.read("0200000000011", now: 1.5)
            #expect(!first && !interrupted && !next && verified)
        }
    }

    @Test func onePackageAcrossDecoderFormats() {
        let bottle = CatalogProduct(id: soda, name: "River Pear", sku: "P", barcode: "200000000011")
        let pack = CatalogProduct(id: cola, name: "River Pear Six Pack", sku: "P6", barcode: "200000000028")
        let rows = [bottle, pack]
        #expect(uniqueBarcodeOrSku(in: rows, rawValue: "0200000000011") == soda)
        #expect(uniqueBarcodeOrSku(in: rows, rawValue: "00200000000028") == cola)
        #expect(uniqueBarcodeOrSku(in: rows, rawValue: "0200000000011", allowAliases: false) == nil)
        #expect(uniqueBarcodeOrSku(in: rows, rawValue: "20000000001") == nil)
        #expect(uniqueBarcodeOrSku(in: rows, rawValue: "0200000000012") == nil)
        var collision = pack
        collision.sku = "0200000000011"
        #expect(uniqueBarcodeOrSku(in: [bottle, collision], rawValue: collision.sku) == nil)
        #expect(uniqueBarcodeOrSku(in: [collision], rawValue: "200000000011") == nil)
        collision.barcode = "00200000000011"
        #expect(uniqueBarcodeOrSku(in: [bottle, collision], rawValue: "200000000011") == nil)
    }

    @Test func nilContextRefusesAndOpensNoDirectory() {
        let bytes = MemoryTenantInventoryBytes(files: [path(tenantA): data(soda, "Test Soda", "SODA-1", "111")])
        let catalog = FileTenantBoundCatalog(bytes: bytes)
        let barcode = catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: nil)
        let labels = catalog.matchLabelLines(lines: ["Test Soda"], tenantId: tenantA, context: nil)
        let names = catalog.productLabels(tenantId: tenantA, context: nil)

        #expect(barcode.refused)
        #expect(barcode.productId == nil)
        #expect(labels.refused)
        #expect(labels.candidates.isEmpty)
        #expect(names.isEmpty)
        #expect(bytes.openedPaths.isEmpty)
    }

    @Test func mismatchedTenantRefusesAndDoesNotReturnTheOtherBusiness() {
        let bytes = MemoryTenantInventoryBytes(files: [path(tenantA): data(soda, "Test Soda", "SODA-1", "111")])
        let catalog = FileTenantBoundCatalog(bytes: bytes)
        let result = catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: context(tenantB))

        #expect(result.refused)
        #expect(result.productId == nil)
        #expect(bytes.openedPaths.isEmpty)
    }

    @Test func refusalDoesNotCreateABusinessDirectory() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let catalog = FileTenantBoundCatalog(bytes: RootedTenantInventoryBytes(root: root))
        let result = catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: nil)
        #expect(result.refused)
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Shops").path))
    }

    @Test func matchReadsOnlyTheSelectedBusinessDirectory() {
        let bytes = MemoryTenantInventoryBytes(files: [
            path(tenantA): data(soda, "Test Soda", "SODA-1", "111"),
            path(tenantB): data(cola, "Other Soda", "SODA-1", "111"),
            "collective-inventory.json": data(water, "Global Soda", "GLOBAL", "111"),
        ])
        let catalog = FileTenantBoundCatalog(bytes: bytes)
        let inA = catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: context(tenantA))
        let inB = catalog.matchBarcode(rawValue: "111", tenantId: tenantB, context: context(tenantB))
        let globalLookup = catalog.matchBarcode(rawValue: "GLOBAL", tenantId: tenantA, context: context(tenantA))

        #expect(inA.productId == soda)
        #expect(!inA.refused)
        #expect(inB.productId == cola)
        #expect(globalLookup.productId == nil)
        #expect(bytes.openedPaths == [path(tenantA), path(tenantB), path(tenantA)])
        #expect(!bytes.openedPaths.contains("collective-inventory.json"))
    }

    @Test func rootedReaderNeverOpensTheLegacyGlobalFile() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try data(water, "Global Soda", "GLOBAL", "999").write(to: root.appendingPathComponent("collective-inventory.json"))
        let business = root.appendingPathComponent(path(tenantA))
        try FileManager.default.createDirectory(at: business.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data(soda, "Test Soda", "SODA-1", "111").write(to: business)
        let bytes = RootedTenantInventoryBytes(root: root)
        let catalog = FileTenantBoundCatalog(bytes: bytes)

        let hit = catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: context(tenantA))
        let missedGlobal = catalog.matchBarcode(rawValue: "999", tenantId: tenantA, context: context(tenantA))
        _ = bytes.readIfPresent(relativePath: "../collective-inventory.json")
        _ = bytes.readIfPresent(relativePath: "collective-inventory.json")

        #expect(hit.productId == soda)
        #expect(missedGlobal.productId == nil)
        #expect(bytes.openedPaths == [path(tenantA), path(tenantA)])
        #expect(bytes.rejectedPaths.contains("collective-inventory.json"))
    }

    @Test func uniqueBarcodeOrSkuMatchesAndTwoHitsDoNot() {
        let json = """
        {"products":[
          {"id":"\(soda.uuidString)","name":"Test Soda","sku":"SODA-1","barcode":"111","location":"A","quantity":4},
          {"id":"\(cola.uuidString)","name":"Cola","sku":"COLA-1","barcode":"222","location":"A","quantity":1}
        ]}
        """.data(using: .utf8)!
        let bytes = MemoryTenantInventoryBytes(files: [path(tenantA): json])
        let catalog = FileTenantBoundCatalog(bytes: bytes)
        let context = context(tenantA)

        #expect(catalog.matchBarcode(rawValue: " 111 ", tenantId: tenantA, context: context).productId == soda)
        #expect(catalog.matchBarcode(rawValue: "cola-1", tenantId: tenantA, context: context).productId == cola)

        let ambiguous = """
        {"products":[
          {"id":"\(soda.uuidString)","name":"Test Soda","sku":"SHARED","barcode":"111","location":"A","quantity":4},
          {"id":"\(cola.uuidString)","name":"Cola","sku":"111","barcode":"222","location":"A","quantity":1}
        ]}
        """.data(using: .utf8)!
        bytes.files[path(tenantA)] = ambiguous
        let result = catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: context)
        #expect(result.productId == nil)
        #expect(!result.refused)
    }

    @Test func labelLinesAreRankedAndNeverCertain() {
        let json = """
        {"products":[
          {"id":"\(cheese.uuidString)","name":"Kroger Cheese","sku":"KRO-CHEESE","location":"A","quantity":1},
          {"id":"\(butter.uuidString)","name":"Kroger Butter","sku":"KRO-BUTTER","location":"A","quantity":1},
          {"id":"\(water.uuidString)","name":"Sparkling Water","sku":"WATER-1","location":"A","quantity":1},
          {"id":"\(soda.uuidString)","name":"Archived Soda","sku":"OLD","barcode":"111","location":"A","quantity":1,"isArchived":true}
        ]}
        """.data(using: .utf8)!
        let bytes = MemoryTenantInventoryBytes(files: [path(tenantA): json])
        let catalog = FileTenantBoundCatalog(bytes: bytes)
        let context = context(tenantA)

        let empty = catalog.matchLabelLines(lines: [], tenantId: tenantA, context: context)
        #expect(!empty.refused)
        #expect(empty.candidates.isEmpty)

        let waterMatch = catalog.matchLabelLines(lines: ["Sparkling Water"], tenantId: tenantA, context: context)
        #expect(waterMatch.candidates.map(\.productId) == [water])
        #expect(waterMatch.candidates.allSatisfy { $0.score < 1 })

        let kroger = catalog.matchLabelLines(lines: ["Kroger"], tenantId: tenantA, context: context)
        #expect(kroger.candidates.map(\.productId) == [cheese, butter])
        #expect(kroger.candidates.allSatisfy { $0.score >= labelScoreFloor && $0.score <= 0.95 })
        #expect(catalog.matchBarcode(rawValue: "111", tenantId: tenantA, context: context).productId == nil)
        #expect(bytes.openedPaths.allSatisfy { $0 == path(tenantA) })
    }

    @Test func businessPathRejectsGlobalPracticeAndTraversal() {
        let relative = BusinessCatalogPath.inventoryFile(tenantId: tenantA)
        #expect(relative == "Shops/business-\(tenantA.uuidString.lowercased())/collective-inventory.json")
        #expect(BusinessCatalogPath.isBusinessInventoryFile(relative))
        #expect(!BusinessCatalogPath.isBusinessInventoryFile("collective-inventory.json"))
        #expect(!BusinessCatalogPath.isBusinessInventoryFile("Shops/practice/collective-inventory.json"))
        #expect(!BusinessCatalogPath.isBusinessInventoryFile("Shops/business-\(tenantA.uuidString.lowercased())/../collective-inventory.json"))
    }

    private func context(_ tenant: UUID) -> TenantContext {
        TenantContext(userId: user, tenantId: tenant, role: .staff)
    }

    private func path(_ tenant: UUID) -> String {
        BusinessCatalogPath.inventoryFile(tenantId: tenant)
    }

    private func data(_ id: UUID, _ name: String, _ sku: String, _ barcode: String) -> Data {
        """
        {"products":[{"id":"\(id.uuidString)","name":"\(name)","sku":"\(sku)","barcode":"\(barcode)","location":"A","quantity":4}]}
        """.data(using: .utf8)!
    }
}
