import Foundation
import Testing
@testable import BotCore

private let member = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
private let shop = UUID(uuidString: "20000000-0000-0000-0000-000000000002")!

// Intercept every request in process. No DNS, database, sign-in or real credentials.
private let resumeStock = DispatchSemaphore(value: 0)
private final class StubHTTP: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url, let domain = url.host, domain.hasSuffix(".invalid"),
              request.httpMethod == "GET", request.httpBody == nil,
              request.value(forHTTPHeaderField: "Authorization") == "Bearer fictional",
              request.value(forHTTPHeaderField: "apikey") == "fixture" else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let body: String
        var code = 200
        switch url.path {
        case "/auth/v1/user":
            let id = domain == "other-user.invalid" ? UUID() : member
            body = "{\"id\":\"\(id)\"}"
            if domain == "expired.invalid" { code = 401 }
        case "/rest/v1/memberships":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard request.value(forHTTPHeaderField: "Accept-Profile") == "inventory",
                  items == [
                    URLQueryItem(name: "select", value: "user_id,tenant_id,role,active"),
                    URLQueryItem(name: "user_id", value: "eq." + member.uuidString.lowercased()),
                    URLQueryItem(name: "tenant_id", value: "eq." + shop.uuidString.lowercased()),
                    URLQueryItem(name: "active", value: "eq.true"),
                    URLQueryItem(name: "limit", value: "2")
                  ] else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            let user = domain == "wrong-row.invalid" ? UUID() : member
            let tenant = domain == "wrong-shop.invalid" ? UUID() : shop
            let active = domain != "inactive.invalid"
            let row = """
            {"user_id":"\(user)","tenant_id":"\(tenant)","role":"manager","active":\(active)}
            """
            switch domain {
            case "duplicate.invalid": body = "[\(row),\(row)]"
            case "missing.invalid": body = "[]"
            case "broken.invalid": body = "broken"
            case "forbidden.invalid": code = 403; body = "[\(row)]"
            case "revoked.invalid" where requests.contains(domain), "stock-revoked.invalid" where requests.contains(domain): body = "[]"
            default: body = "[\(row)]"
            }
            requests.record(domain)
        case "/rest/v1/stock_levels":
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard request.value(forHTTPHeaderField: "Accept-Profile") == "inventory",
                  query.count == 6,
                  query.contains(.init(name: "tenant_id", value: "eq." + shop.uuidString.lowercased())),
                  query.contains(.init(name: "products.tenant_id", value: "eq." + shop.uuidString.lowercased())),
                  query.contains(.init(name: "products.location_id", value: "eq." + warehouse.uuidString.lowercased())),
                  query.contains(.init(name: "products.barcode", value: "eq.007")),
                  query.contains(.init(name: "limit", value: "2")),
                  query.contains(.init(name: "select", value: "tenant_id,product_id,on_hand,version,updated_at,products!inner(tenant_id,location_id,id,name,sku,barcode)"))
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            if domain.hasPrefix("held-") {
                requests.record(domain)
                guard resumeStock.wait(timeout: .now() + 5) == .success else {
                    client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
                    return
                }
                requests.record("released-" + domain)
            }
            let location = domain == "other-location.invalid" ? UUID() : warehouse
            let id = domain == "other-product.invalid" ? UUID() : bottle
            let tenant = domain == "other-tenant.invalid" ? UUID() : shop
            let quantity = domain == "zero.invalid" ? 0 : 14
            let row = """
            {"tenant_id":"\(shop)","product_id":"\(bottle)","on_hand":\(quantity),"version":9,
             "updated_at":"2026-01-02T09:30:00.123456+00:00",
             "products":{"id":"\(id)","name":"Bottle","sku":"A7","barcode":"007",
                         "tenant_id":"\(tenant)","location_id":"\(location)"}}
            """
            switch domain {
            case "no-record.invalid": body = "[]"
            case "ambiguous.invalid": body = "[\(row),\(row)]"
            case "no-quantity.invalid": body = "[\(row)]".replacingOccurrences(of: "\"on_hand\":14", with: "\"on_hand\":null")
            case "future.invalid": body = "[\(row)]".replacingOccurrences(of: "2026-", with: "2999-")
            default: body = "[\(row)]"
            }
        default:
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil,
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

private final class RequestLog: @unchecked Sendable {
    private let lock = NSLock()
    private var domains = Set<String>()
    func contains(_ domain: String) -> Bool { lock.withLock { domains.contains(domain) } }
    func record(_ domain: String) { lock.withLock { _ = domains.insert(domain) } }
}
private let requests = RequestLog()

@MainActor private final class TestHost: LocationInventoryHost {
    var selectedLocation: UUID? = warehouse
    var identity: HostIdentity? = HostIdentity(generation: UUID(), user: member, tenant: shop,
        expires: .now.addingTimeInterval(600), accessToken: "fictional")
    var serviceOrigin = URL(string: "https://ok.invalid")!
    let publicClientKey = "fixture"
    var reads = 0
    var logout = false

    func evidence(for access: BotAccess) async throws -> InventoryEvidence {
        reads += 1
        if logout { identity = nil }
        let item = StockLine(barcode: "007", product: "Demo", sealed: 2, perPack: 6,
                             loose: 3, expected: 14, minimum: 10)
        return InventoryEvidence(access: access, capturedAt: .now,
            snapshot: StockSnapshot(company: shop, revision: 4, items: [item]))
    }

    func lookup(_ origin: String) async throws -> StockAnswer {
        serviceOrigin = URL(string: origin)!
        return try await ConnectedInventory.lookup(host: self, barcode: "007", testProtocol: StubHTTP.self)
    }
}

@MainActor struct HostInventoryTests {
    @Test func success() async throws {
        let host = TestHost()
        let result = try await host.lookup("https://ok.invalid")
        #expect(result.units == 15 && result.tenantId == shop && result.revision == 4)
        #expect(host.reads == 1)
    }

    @Test(arguments: ["other-user", "expired", "duplicate", "wrong-row", "wrong-shop",
                      "inactive", "missing", "broken", "forbidden"])
    func noEvidenceOnFailure(_ domain: String) async throws {
        let host = TestHost()
        do {
            _ = try await host.lookup("https://" + domain + ".invalid")
            Issue.record("Accepted invalid session")
        } catch BotError.denied {}
        #expect(host.reads == 0)
    }

    @Test func revocationAndLogout() async throws {
        for logout in [true, false] {
            let host = TestHost()
            host.logout = logout
            do {
                _ = try await host.lookup(logout ? "https://ok.invalid" : "https://revoked.invalid")
                Issue.record("Leaked stale evidence")
            } catch BotError.denied {}
            #expect(host.reads == 1)
        }
    }

    @Test func invalidConfiguration() async throws {
        let host = TestHost()
        for url in ["http://ok.invalid", "https://ok.invalid/path", "https://user@ok.invalid"] {
            do {
                _ = try await host.lookup(url)
                Issue.record("Unsafe origin")
            } catch BotError.denied {}
        }
        host.identity = HostIdentity(generation: UUID(), user: member, tenant: shop,
                                     expires: .distantPast, accessToken: "fictional")
        do {
            _ = try await host.lookup("https://ok.invalid")
            Issue.record("Expired")
        } catch BotError.denied {}
        host.identity = nil
        do {
            _ = try await host.lookup("https://ok.invalid")
            Issue.record("Signed out")
        } catch BotError.denied {}
        #expect(host.reads == 0)
    }
}

private let warehouse = UUID()
private let bottle = UUID()

@MainActor struct RecordedStockTests {
    private func lookup(_ domain: String, code: String = "007") async throws -> RecordedStock {
        let host = TestHost()
        host.serviceOrigin = URL(string: "https://" + domain + ".invalid")!
        let answer = try await ConnectedInventory.recordedStock(host: host, barcode: code, testProtocol: StubHTTP.self)
        #expect(host.reads == 0)
        return answer
    }

    @Test func recordedVersusPhysical() async throws {
        let result = try await lookup("stock")
        #expect(result.onHand == 14 && result.version == 9 && result.sku == "A7")
        #expect(result.product == bottle && result.location == warehouse)
        #expect(result.summary.contains("unknown"))
        func observation(_ packs: Int = 1, _ size: Int? = 6, version: Int64 = 9,
                         location: UUID = warehouse) -> ShelfObservation {
            ShelfObservation(tenant: shop, location: location, product: bottle, comparedVersion: version,
                             sealed: packs, verifiedPackSize: size, loose: 7)
        }
        #expect(try result.difference(from: observation()) == -1)
        #expect(try result.difference(from: observation(0, nil)) == -7)
        #expect(throws: BotError.self) { try result.difference(from: observation(1, nil)) }
        #expect(throws: BotError.self) { try result.difference(from: observation(Int.max)) }
        #expect(throws: BotError.self) { try result.difference(from: observation(version: 8)) }
        #expect(throws: BotError.self) { try result.difference(from: observation(location: UUID())) }
    }

    @Test func missingIsNotZero() async throws {
        let result = try await lookup("zero")
        #expect(result.onHand == 0)
        do {
            _ = try await lookup("no-record")
            Issue.record("No matching record")
        } catch BotError.missing {}
    }

    @Test(arguments: ["other-location", "other-product", "other-tenant", "stock-revoked"])
    func refused(_ domain: String) async throws {
        do {
            _ = try await lookup(domain)
            Issue.record("Scope violation")
        } catch BotError.denied {}
    }

    @Test(arguments: ["ambiguous", "no-quantity", "future"])
    func invalid(_ domain: String) async throws {
        do {
            _ = try await lookup(domain)
            Issue.record("Invalid stock accepted")
        } catch BotError.invalid {}
    }

    @Test func requiresLocationAndExactCode() async throws {
        let host = TestHost()
        host.selectedLocation = nil
        do {
            _ = try await ConnectedInventory.recordedStock(host: host, barcode: "007", testProtocol: StubHTTP.self)
            Issue.record("Missing location")
        } catch BotError.denied {}
        do {
            _ = try await lookup("stock", code: "007*")
            Issue.record("Invalid barcode")
        } catch BotError.invalid {}
    }
}

@MainActor struct DelayedLookupTests {
    @Test func repliesAcrossSessionChanges() async throws {
        for change in ["control", "company", "store", "user", "logout", "return"] {
            let host = TestHost()
            let domain = "held-" + change + ".invalid"
            host.serviceOrigin = URL(string: "https://" + domain)!
            let request = Task {
                try await ConnectedInventory.recordedStock(host: host, barcode: "007",
                                                           testProtocol: StubHTTP.self)
            }
            let deadline = ContinuousClock.now + .seconds(3)
            while !requests.contains(domain) && ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(5))
            }
            guard requests.contains(domain) else {
                resumeStock.signal()
                request.cancel()
                Issue.record("Stock response never reached the gate for \(change)")
                return
            }
            let initial = try #require(host.identity)
            switch change {
            case "control": break
            case "store": host.selectedLocation = UUID()
            case "logout": host.identity = nil
            default:
                if change == "return" {
                    host.selectedLocation = UUID()
                    host.selectedLocation = warehouse
                }
                host.identity = HostIdentity(generation: change == "return" ? UUID() : initial.generation,
                    user: change == "user" ? UUID() : member,
                    tenant: change == "company" ? UUID() : shop,
                    expires: initial.expires, accessToken: initial.accessToken)
            }
            resumeStock.signal()
            do {
                let result = try await request.value
                #expect(change == "control" && result.onHand == 14)
            } catch BotError.denied {
                #expect(change != "control")
            }
            #expect(requests.contains("released-" + domain))
        }
    }
}
