import Foundation
import Testing
@testable import CollectiveVision

/// Unknown-barcode lookup tests, added 2026-12-16. Fake transport only; not run (no Xcode here).
private final class FakeLookupTransport: ProductLookupTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var _requests: [LookupHTTPRequest] = []
    var handler: @Sendable (LookupHTTPRequest) throws -> LookupHTTPResponse

    init(_ handler: @escaping @Sendable (LookupHTTPRequest) throws -> LookupHTTPResponse) {
        self.handler = handler
    }

    var requests: [LookupHTTPRequest] {
        lock.lock(); defer { lock.unlock() }
        return _requests
    }

    func execute(_ request: LookupHTTPRequest) async throws -> LookupHTTPResponse {
        lock.lock(); _requests.append(request); lock.unlock()
        return try handler(request)
    }
}

private let nutella = "3017620422003"
private let nutellaBody = Data(#"{"code":"3017620422003","product":{"brands":"Ferrero, Nutella","product_name":"Nutella","quantity":"400 g e"},"status":1,"status_verbose":"product found"}"#.utf8)
private let testUA = "CollectiveVision/0.1 (set-contact-in-local-config)"

@Suite("Open Food Facts unknown-barcode lookup")
struct OpenFoodFactsLookupTests {
    @Test func localMatchShortCircuitsWithNoNetworkCall() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA)
        #expect(await lookup.resolve(code: nutella, localMatch: true, tenantKey: nil) == .localMatch)
        #expect(fake.requests.isEmpty)
        #expect(await lookup.networkCalls == 0)
    }

    @Test func unknownBarcodeWithHitReturnsNameBrandAndQuantity() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA)
        let outcome = await lookup.resolve(code: nutella, localMatch: false, tenantKey: nil)
        #expect(outcome == .found(OffProductSuggestion(code: nutella, name: "Nutella", brand: "Ferrero, Nutella", quantity: "400 g e"), fromCache: false))
    }

    @Test func notFoundAndNonFoodAndEmptyName() async {
        let missing = FakeLookupTransport { _ in LookupHTTPResponse(status: 404, body: Data(#"{"code":"0041196001234","status":0,"status_verbose":"product not found"}"#.utf8)) }
        #expect(await UnknownBarcodeLookup(transport: missing, userAgent: testUA).resolve(code: "0041196001234", localMatch: false, tenantKey: nil)
            == .notAvailable(message: ProductLookupCopy.notFound, reason: .notFound))

        let nonFood = FakeLookupTransport { _ in LookupHTTPResponse(status: 404, body: Data(#"{"code":"0730143318327","status":0,"status_verbose":"product found with a different product type: product"}"#.utf8)) }
        #expect(await UnknownBarcodeLookup(transport: nonFood, userAgent: testUA).resolve(code: "0730143318327", localMatch: false, tenantKey: nil)
            == .notAvailable(message: ProductLookupCopy.notFound, reason: .notFound))

        let empty = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: Data(#"{"code":"3017620422003","product":{"brands":"Ferrero","product_name":"","quantity":"400 g"},"status":1}"#.utf8)) }
        #expect(await UnknownBarcodeLookup(transport: empty, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: nil)
            == .notAvailable(message: ProductLookupCopy.notFound, reason: .emptyName))
    }

    @Test func malformedJsonTimeoutAnd429() async {
        let bad = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: Data("<html>".utf8)) }
        #expect(await UnknownBarcodeLookup(transport: bad, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: nil)
            == .notAvailable(message: ProductLookupCopy.notFound, reason: .malformed))

        let slow = FakeLookupTransport { _ in throw LookupTransportError.timedOut }
        #expect(await UnknownBarcodeLookup(transport: slow, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: nil)
            == .notAvailable(message: ProductLookupCopy.notFound, reason: .timeout))

        let limited = FakeLookupTransport { _ in LookupHTTPResponse(status: 429, body: Data()) }
        #expect(await UnknownBarcodeLookup(transport: limited, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: nil)
            == .notAvailable(message: ProductLookupCopy.notFound, reason: .rateLimitedServer))
    }

    @Test func offlineSaysNameUnavailable() async {
        let fake = FakeLookupTransport { _ in throw LookupTransportError.offline }
        #expect(await UnknownBarcodeLookup(transport: fake, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: nil)
            == .notAvailable(message: "name unavailable", reason: .offline))
    }

    @Test func invalidCodeRejectedWithoutNetworkCall() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA)
        for bad in ["1234567", "123456789012345", "ABC12345678", "https://example.com", "301762042200a", ""] {
            #expect(await lookup.resolve(code: bad, localMatch: false, tenantKey: nil) == .invalidCode)
        }
        #expect(fake.requests.isEmpty)
    }

    @Test func requestCarriesOnlyTheBarcodeAndUserAgentWithNoBody() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        _ = await UnknownBarcodeLookup(transport: fake, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: "tenant-a")
        let request = try! #require(fake.requests.first)
        #expect(request.method == "GET")
        #expect(request.body == nil)
        #expect(request.url.absoluteString == "https://world.openfoodfacts.org/api/v3.6/product/3017620422003.json?fields=code,product_name,brands,quantity")
        #expect(Set(request.headers.keys) == ["User-Agent", "Accept"])
        #expect(request.headers["User-Agent"] == testUA)
        #expect(!request.url.absoluteString.contains("tenant"))
        #expect(request.timeout == 5)
    }

    @Test func userAgentPlaceholderAndContact() {
        #expect(OpenFoodFactsConfig.userAgent(appVersion: "0.1", contact: nil) == "CollectiveVision/0.1 (set-contact-in-local-config)")
        #expect(OpenFoodFactsConfig.userAgent(appVersion: "0.1", contact: "$(OFF_CONTACT)") == "CollectiveVision/0.1 ($(OFF_CONTACT))")
        #expect(OpenFoodFactsConfig.userAgent(appVersion: "0.1", contact: "contact-from-local-config") == "CollectiveVision/0.1 (contact-from-local-config)")
    }

    @Test func cacheHitAndPerTenantKey() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA)
        _ = await lookup.resolve(code: nutella, localMatch: false, tenantKey: "a")
        let second = await lookup.resolve(code: nutella, localMatch: false, tenantKey: "a")
        #expect(second == .found(OffProductSuggestion(code: nutella, name: "Nutella", brand: "Ferrero, Nutella", quantity: "400 g e"), fromCache: true))
        #expect(fake.requests.count == 1)
        _ = await lookup.resolve(code: nutella, localMatch: false, tenantKey: "b")
        #expect(fake.requests.count == 2)
    }

    @Test func sixteenthLookupWithinAMinuteIsRefused() async {
        final class Clock: @unchecked Sendable { var now = Date(timeIntervalSince1970: 1_000_000) }
        let clock = Clock()
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA, clock: { clock.now })
        for i in 0..<15 {
            _ = await lookup.resolve(code: String(4_000_000_000_000 + i), localMatch: false, tenantKey: nil)
            clock.now = clock.now.addingTimeInterval(1)
        }
        #expect(fake.requests.count == 15)
        let sixteenth = await lookup.resolve(code: "4000000000099", localMatch: false, tenantKey: nil)
        #expect(sixteenth == .notAvailable(message: ProductLookupCopy.notFound, reason: .rateLimitedClient))
        #expect(fake.requests.count == 15)
    }

    @Test func disabledToggleMakesNoNetworkCall() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        #expect(await UnknownBarcodeLookup(transport: fake, userAgent: testUA).resolve(code: nutella, localMatch: false, tenantKey: nil, lookupEnabled: false) == .disabled)
        #expect(fake.requests.isEmpty)
    }

    @Test @MainActor func screenModelLookupNeverChangesProductsOrMovementsAndSkipsLocalMatch() async throws {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 200, body: nutellaBody) }
        let known = InventoryProduct(name: "Known", sku: "K-1", location: "A", quantity: 3, barcode: "5449000000996")
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let model = InventoryScreenModel(store: InventoryStore(fileURL: directory.appendingPathComponent("inventory.json")), initialProducts: [known], lookupTransport: fake)
        let productsBefore = model.products
        let movementsBefore = model.movements

        model.acceptScannedBarcode("5449000000996")
        try await Task.sleep(for: .milliseconds(200))
        #expect(fake.requests.isEmpty)
        #expect(model.lookupCode == nil)

        model.acceptScannedBarcode(nutella)
        for _ in 0..<50 where model.lookupPending { try await Task.sleep(for: .milliseconds(50)) }
        #expect(model.products == productsBefore)
        #expect(model.movements == movementsBefore)
        #expect(model.pendingApprovals.isEmpty)
    }

    @Test func scannerIsBarcodeOnlyAndSavesNoFrame() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let scanner = try String(contentsOf: root.appendingPathComponent("CollectiveVision/Inventory/BarcodeScannerView.swift"), encoding: .utf8)
        #expect(scanner.contains("recognizedDataTypes: [.barcode()]"))
        #expect(!scanner.contains(".text"))
        for forbidden in ["write(to", "FileManager", "UIImageWriteToSavedPhotosAlbum", "URLSession", "jpegData", "pngData"] {
            #expect(!scanner.contains(forbidden), "scanner must not use \(forbidden)")
        }
        let lookup = try String(contentsOf: root.appendingPathComponent("CollectiveVision/Inventory/OpenFoodFactsLookup.swift"), encoding: .utf8)
        for forbidden in ["InventoryStore", "Square", "Supabase", "save("] {
            #expect(!lookup.contains(forbidden), "lookup must not reference \(forbidden)")
        }
    }

    @Test func newStringsAvoidBannedWords() {
        let strings = [
            ProductLookupCopy.suggestionLabel, ProductLookupCopy.disclosure, ProductLookupCopy.attribution,
            ProductLookupCopy.notFound, ProductLookupCopy.offline, ProductLookupCopy.lookingUp,
            ProductLookupCopy.scannerNotice, ProductLookupCopy.toggleLabel,
        ]
        for s in strings {
            for banned in ["nothing leaves your device", "private", "anonymous", "verified"] {
                #expect(!s.lowercased().contains(banned))
            }
        }
        #expect(ProductLookupCopy.scannerNotice == "Point the camera at shelves and products, not people.")
    }
}

@Suite("Open Food Facts fallback chain (v3.6)")
struct OpenFoodFactsFallbackTests {
    static let miss = Data(#"{"code":"0041196001234","errors":[{"message":{"id":"product_not_found"}}],"result":{"id":"product_not_found"},"status":"failure"}"#.utf8)
    static let different = Data(#"{"code":"0730143318327","errors":[{"message":{"id":"product_found_with_a_different_product_type"}}],"result":{"id":"product_found_with_a_different_product_type"},"status":"failure"}"#.utf8)
    static func hit(_ name: String, _ brand: String, _ qty: String) -> Data {
        Data(#"{"code":"x","errors":[],"product":{"brands":"\(brand)","product_name":"\(name)","quantity":"\(qty)"},"result":{"id":"product_found"},"status":"success"}"#.utf8)
    }
    static func host(_ r: LookupHTTPRequest) -> String { r.url.host ?? "" }

    @Test func chainOrder() {
        #expect(OpenFoodFactsConfig.sources.map(\.host) == ["world.openfoodfacts.org", "world.openproductsfacts.org", "world.openbeautyfacts.org", "world.openpetfoodfacts.org"])
        #expect(OpenFoodFactsConfig.apiVersion == "v3.6")
    }

    @Test func fallbackHopToProductsThenBeautyThenPetFood() async {
        for (index, name) in [(1, "Open Products Facts"), (2, "Open Beauty Facts"), (3, "Open Pet Food Facts")] {
            let fake = FakeLookupTransport { req in
                let h = Self.host(req)
                let target = OpenFoodFactsConfig.sources[index].host
                return h == target ? LookupHTTPResponse(status: 200, body: Self.hit("Hit", "", "1")) : LookupHTTPResponse(status: 404, body: Self.different)
            }
            let outcome = await UnknownBarcodeLookup(transport: fake, userAgent: testUA).resolve(code: "0730143318327", localMatch: false, tenantKey: nil)
            guard case .found(let s, _) = outcome else { Issue.record("expected hit on \(name)"); continue }
            #expect(s.source.databaseName == name)
            #expect(s.attributionText == "Product data from \(name) (ODbL)")
            #expect(fake.requests.count == index + 1)
        }
    }

    @Test func missOnEveryHostIsNotFoundAndSameRequestEachHost() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 404, body: Self.miss) }
        let outcome = await UnknownBarcodeLookup(transport: fake, userAgent: testUA).resolve(code: "0041196001234", localMatch: false, tenantKey: "tenant-a")
        #expect(outcome == .notAvailable(message: ProductLookupCopy.notFound, reason: .notFound))
        #expect(fake.requests.count == 4)
        for r in fake.requests {
            #expect(r.method == "GET")
            #expect(r.body == nil)
            #expect(r.url.absoluteString.hasSuffix("/api/v3.6/product/0041196001234.json?fields=code,product_name,brands,quantity"))
            #expect(r.headers["User-Agent"] == testUA)
        }
    }

    @Test func serviceUnavailable503BacksOff() async {
        final class Clock: @unchecked Sendable { var now = Date(timeIntervalSince1970: 2_000_000) }
        let clock = Clock()
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 503, body: Data()) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA, clock: { clock.now })
        #expect(await lookup.resolve(code: nutella, localMatch: false, tenantKey: nil) == .notAvailable(message: ProductLookupCopy.notFound, reason: .serviceUnavailable))
        clock.now = clock.now.addingTimeInterval(10)
        #expect(await lookup.resolve(code: "5449000000996", localMatch: false, tenantKey: nil) == .notAvailable(message: ProductLookupCopy.notFound, reason: .backingOff))
        #expect(fake.requests.count == 1)
    }

    @Test func limiterCountsEachFallbackHop() async {
        let fake = FakeLookupTransport { _ in LookupHTTPResponse(status: 404, body: Self.miss) }
        let lookup = UnknownBarcodeLookup(transport: fake, userAgent: testUA)
        for i in 0..<3 { _ = await lookup.resolve(code: String(5_000_000_000_000 + i), localMatch: false, tenantKey: nil) }
        #expect(fake.requests.count == 12)
        let fourth = await lookup.resolve(code: "5000000000099", localMatch: false, tenantKey: nil)
        #expect(fourth == .notAvailable(message: ProductLookupCopy.notFound, reason: .rateLimitedClient))
        #expect(fake.requests.count == 15)
    }

    @Test func suggestionFormattingAndAttributionLinks() {
        let empty = OffProductSuggestion(code: "9999999999994", name: "Light & Free SKYR A BOIRE", brand: "   ", quantity: "")
        #expect(empty.titleLine == "Light & Free SKYR A BOIRE")
        #expect(empty.brandLine == nil)
        let pepsi = OffProductSuggestion(code: "0012000140525", name: "Pepsi Soda", brand: " Pepsi, Cola ", quantity: "355 ml")
        #expect(pepsi.titleLine == "Pepsi Soda · 355 ml")
        #expect(pepsi.brandLine == "Pepsi, Cola")
        let amd = OffProductSuggestion(code: "0730143318327", name: "AMD", brand: "AMD", quantity: "1", source: OpenFoodFactsConfig.sources[1])
        #expect(amd.attributionURL?.absoluteString == "https://world.openproductsfacts.org/product/0730143318327")
        #expect(OpenFoodFactsConfig.sources[0].homepageURL?.absoluteString == "https://world.openfoodfacts.org/")
    }
}

@Suite("Committed source email scan")
struct CommittedSourceEmailScanTests {
    @Test func noEmailAddressInCommittedIOSSource() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let regex = try NSRegularExpression(pattern: "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}")
        var hits: [String] = []
        let folders = ["CollectiveVision", "CollectiveVisionTests"].map { root.appendingPathComponent($0) }
            + [root.appendingPathComponent("CollectiveVision-Info.plist"), root.appendingPathComponent("OffContact.xcconfig"),
               root.appendingPathComponent("OffContact.local.xcconfig.example")]
        for folder in folders {
            var files: [URL] = [folder]
            if let e = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil) {
                files = e.compactMap { $0 as? URL }
            }
            for file in files where ["swift", "plist", "xcconfig", "example"].contains(file.pathExtension) {
                guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
                let range = NSRange(text.startIndex..., in: text)
                for m in regex.matches(in: text, range: range) {
                    let value = String(text[Range(m.range, in: text)!])
                    if !value.hasSuffix("@example.com") && !value.hasSuffix("@example.org") {
                        hits.append("\(file.lastPathComponent): \(value)")
                    }
                }
            }
        }
        #expect(hits.isEmpty, "email-like strings in committed source: \(hits)")
    }
}
