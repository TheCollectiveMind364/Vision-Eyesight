import Foundation

// Provisioned by the signed-in host, never decoded from chat or imported inventory.
// The host must rotate generation on sign-in, sign-out, token refresh or shop switch.
struct HostIdentity: Equatable {
    let generation: UUID
    let user: UUID
    let tenant: UUID
    let expires: Date
    let accessToken: String
}

@MainActor protocol InventoryHost: AnyObject {
    var identity: HostIdentity? { get }
    var serviceOrigin: URL { get }
    var publicClientKey: String { get }
    func evidence(for access: BotAccess) async throws -> InventoryEvidence
}

private final class StopRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

// A short-lived reader for a single selected business. A new login requires a new reader.
@MainActor private final class HostInventoryReader: InventoryReader {
    private let host: any InventoryHost
    private let identity: HostIdentity
    private let origin: URL
    private let publicKey: String
    private let network: URLSession
    private var authorized: BotAccess?

    var userId: UUID? { valid ? identity.user : nil }
    var sessionId: UUID { identity.generation }

    private var valid: Bool {
        host.serviceOrigin == origin && host.publicClientKey == publicKey &&
        host.identity == identity && identity.expires.timeIntervalSinceNow > 30
    }

    init(host: any InventoryHost, testProtocol: URLProtocol.Type?) throws {
        let origin = host.serviceOrigin
        let publicKey = host.publicClientKey
        guard let identity = host.identity, identity.expires.timeIntervalSinceNow > 30,
              !identity.accessToken.isEmpty, !publicKey.isEmpty,
              !publicKey.hasPrefix("sb_secret_"),
              origin.scheme == "https", let domain = origin.host, !domain.isEmpty,
              origin.user == nil, origin.password == nil, origin.port == nil,
              origin.query == nil, origin.fragment == nil,
              origin.absoluteString == "https://" + domain || origin.absoluteString == "https://" + domain + "/"
        else { throw BotError.denied }
        self.host = host
        self.identity = identity
        self.origin = origin
        self.publicKey = publicKey
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForResource = 12
        if let testProtocol {
            guard domain.hasSuffix(".invalid") else { throw BotError.denied }
            config.protocolClasses = [testProtocol]
        }
        network = URLSession(configuration: config, delegate: StopRedirects(), delegateQueue: nil)
    }

    deinit { network.invalidateAndCancel() }

    private struct Row: Decodable {
        let user_id: UUID
        let tenant_id: UUID
        let active: Bool
        let role: String
    }

    private struct Account: Decodable { let id: UUID }

    private func fetch(_ endpoint: URL) async throws -> Data {
        guard valid else { throw BotError.denied }
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData)
        if endpoint.path == "/rest/v1/memberships" {
            request.setValue("inventory", forHTTPHeaderField: "Accept-Profile")
        }
        request.setValue(publicKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer " + identity.accessToken, forHTTPHeaderField: "Authorization")
        let data: Data
        do {
            let (body, response) = try await network.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  http.url == endpoint, body.count <= 4096 else { throw BotError.denied }
            data = body
        } catch { throw BotError.denied }
        try Task.checkCancellation()
        guard valid else { throw BotError.denied }
        return data
    }

    func memberships() async throws -> [BotMembership] {
        authorized = nil
        try Task.checkCancellation()
        guard valid else { throw BotError.denied }
        let account = try await fetch(origin.appending(path: "auth/v1/user"))
        guard let user = try? JSONDecoder().decode(Account.self, from: account),
              user.id == identity.user else { throw BotError.denied }
        var endpoint = origin.appending(path: "rest/v1/memberships")
        endpoint.append(queryItems: [
            URLQueryItem(name: "select", value: "user_id,tenant_id,role,active"),
            URLQueryItem(name: "user_id", value: "eq." + identity.user.uuidString.lowercased()),
            URLQueryItem(name: "tenant_id", value: "eq." + identity.tenant.uuidString.lowercased()),
            URLQueryItem(name: "active", value: "eq.true"),
            URLQueryItem(name: "limit", value: "2")
        ])
        let data = try await fetch(endpoint)
        guard valid, let rows = try? JSONDecoder().decode([Row].self, from: data),
              rows.count == 1, let row = rows.first, row.active,
              row.user_id == identity.user, row.tenant_id == identity.tenant,
              ["staff", "manager", "owner"].contains(row.role) else { throw BotError.denied }
        authorized = BotAccess(userId: row.user_id, tenantId: row.tenant_id,
                               role: row.role, sessionId: sessionId)
        return [BotMembership(tenantId: row.tenant_id, role: row.role, active: true)]
    }

    func read(_ access: BotAccess) async throws -> InventoryEvidence {
        guard valid, authorized == access else { throw BotError.denied }
        authorized = nil
        try Task.checkCancellation()
        let result = try await host.evidence(for: access)
        guard valid, result.access == access else { throw BotError.denied }
        return result
    }
}

// Only expose a complete lookup. No reusable authorization survives the final check.
@MainActor enum ConnectedInventory {
    static func lookup(host: any InventoryHost,
                       barcode: String, testProtocol: URLProtocol.Type? = nil) async throws -> StockAnswer {
        guard let tenant = host.identity?.tenant else { throw BotError.denied }
        let reader = try HostInventoryReader(host: host, testProtocol: testProtocol)
        return try await InventorySession(reader).lookup(tenant: tenant, barcode: barcode)
    }
}
