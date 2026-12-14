import Foundation
import Testing
@testable import BotCore

private let member = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
private let shop = UUID(uuidString: "20000000-0000-0000-0000-000000000002")!

// Intercept every request in process. No DNS, database, sign-in or real credentials.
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
            case "revoked.invalid" where requests.contains(domain): body = "[]"
            default: body = "[\(row)]"
            }
            requests.record(domain)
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

@MainActor private final class TestHost: InventoryHost {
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
