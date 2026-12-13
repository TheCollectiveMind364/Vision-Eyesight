import Foundation
import Security

struct SupabaseUser: Codable, Equatable {
    let id: UUID
    let email: String?
}

struct SupabaseSession: Codable, Equatable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: TimeInterval
    let user: SupabaseUser

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresAt = "expires_at"
        case expiresIn = "expires_in"
        case user
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try values.decode(String.self, forKey: .accessToken)
        refreshToken = try values.decode(String.self, forKey: .refreshToken)
        let absolute = try values.decodeIfPresent(TimeInterval.self, forKey: .expiresAt)
        let relative = try values.decodeIfPresent(TimeInterval.self, forKey: .expiresIn) ?? 3600
        expiresAt = absolute ?? Date().timeIntervalSince1970 + relative
        user = try values.decode(SupabaseUser.self, forKey: .user)
    }

    var needsRefresh: Bool { expiresAt <= Date().timeIntervalSince1970 + 30 }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(accessToken, forKey: .accessToken)
        try values.encode(refreshToken, forKey: .refreshToken)
        try values.encode(expiresAt, forKey: .expiresAt)
        try values.encode(user, forKey: .user)
    }
}

struct TenantMembership: Decodable, Identifiable, Equatable {
    let tenantId: UUID
    let role: String
    let active: Bool
    /// Business name from the RLS-visible tenants row; nil if not readable.
    let tenantName: String?
    var id: UUID { tenantId }

    var displayName: String { tenantName ?? "Business \(tenantId.uuidString.lowercased().prefix(8))" }
    var roleLabel: String { role.prefix(1).uppercased() + role.dropFirst() }

    enum CodingKeys: String, CodingKey {
        case tenantId = "tenant_id"
        case role, active
        case tenant = "tenants"
    }

    private struct TenantRow: Decodable { let name: String? }

    init(tenantId: UUID, role: String, active: Bool, tenantName: String?) {
        self.tenantId = tenantId
        self.role = role
        self.active = active
        self.tenantName = tenantName
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        tenantId = try values.decode(UUID.self, forKey: .tenantId)
        role = try values.decode(String.self, forKey: .role)
        active = try values.decode(Bool.self, forKey: .active)
        tenantName = try values.decodeIfPresent(TenantRow.self, forKey: .tenant)?.name
    }
}

/// Which business the signed-in person is working in (INV-12, issue #70).
/// One membership is chosen automatically; more than one requires an explicit choice.
/// A saved choice is only honored while it is still an active membership.
enum ActiveBusinessResolution: Equatable {
    case none
    case selected(TenantMembership)
    case needsChoice([TenantMembership])

    static func resolve(_ memberships: [TenantMembership], savedTenantId: UUID?) -> ActiveBusinessResolution {
        let active = memberships.filter(\.active)
        if active.isEmpty { return .none }
        if active.count == 1 { return .selected(active[0]) }
        if let savedTenantId, let saved = active.first(where: { $0.tenantId == savedTenantId }) {
            return .selected(saved)
        }
        return .needsChoice(active.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending })
    }
}

/// Remembers the chosen business per user on this device. Not a secret and not an
/// authorization: the server re-checks membership on every request.
struct ActiveBusinessStore {
    var defaults: UserDefaults = .standard
    private func key(_ user: UUID) -> String { "activeBusiness.\(user.uuidString)" }

    func load(for user: UUID) -> UUID? {
        defaults.string(forKey: key(user)).flatMap(UUID.init(uuidString:))
    }
    func save(_ tenant: UUID, for user: UUID) { defaults.set(tenant.uuidString, forKey: key(user)) }
    func clear(for user: UUID) { defaults.removeObject(forKey: key(user)) }
}

enum SupabaseAuthError: LocalizedError {
    case missingConfiguration
    case invalidResponse
    case http(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Online inventory is unavailable: Supabase URL or public client key is not configured."
        case .invalidResponse:
            return "Supabase returned an invalid response."
        case let .http(code, message):
            return message.isEmpty ? "Supabase request failed (\(code))." : message
        }
    }
}

/// Minimal native Auth + PostgREST client. Tenant authorization remains enforced by database RLS.
final class SupabaseAuthClient: Sendable {
    private let baseURL: URL
    private let anonKey: String
    private let session: URLSession

    init(info: [String: Any] = Bundle.main.infoDictionary ?? [:], session: URLSession = .shared) throws {
        guard
            let urlText = info["SUPABASE_URL"] as? String, let url = URL(string: urlText),
            url.scheme == "https",
            let key = info["SUPABASE_ANON_KEY"] as? String, !key.isEmpty,
            !key.contains("$(")
        else { throw SupabaseAuthError.missingConfiguration }
        baseURL = url
        anonKey = key
        self.session = session
    }

    func signIn(email: String, password: String) async throws -> SupabaseSession {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !password.isEmpty else {
            throw SupabaseAuthError.invalidResponse
        }
        return try await send(path: "/auth/v1/token?grant_type=password",
                              method: "POST",
                              body: ["email": email.trimmingCharacters(in: .whitespacesAndNewlines), "password": password])
    }

    func refresh(_ current: SupabaseSession) async throws -> SupabaseSession {
        try await send(path: "/auth/v1/token?grant_type=refresh_token",
                       method: "POST", body: ["refresh_token": current.refreshToken])
    }

    func signOut(_ current: SupabaseSession) async throws {
        var request = makeRequest(path: "/auth/v1/logout", method: "POST", accessToken: current.accessToken)
        request.httpBody = Data()
        let (_, response) = try await session.data(for: request)
        try validate(response: response, data: Data())
    }

    /// The user ID and role are derived from the JWT/RLS-visible row, never caller parameters.
    /// Only the signed-in user's own rows: RLS also lets members see co-members of
    /// their businesses, which must not be mistaken for extra businesses.
    static func membershipsPath(for user: UUID) -> String {
        "/rest/v1/memberships?select=tenant_id,role,active,tenants(name)&active=eq.true&user_id=eq.\(user.uuidString.lowercased())"
    }

    func memberships(for current: SupabaseSession) async throws -> [TenantMembership] {
        var request = makeRequest(
            path: Self.membershipsPath(for: current.user.id),
            method: "GET", accessToken: current.accessToken
        )
        request.setValue("inventory", forHTTPHeaderField: "Accept-Profile")
        let (data, response) = try await session.data(for: request)
        try validate(response: response, data: data)
        let rows = try JSONDecoder().decode([TenantMembership].self, from: data)
        guard rows.allSatisfy({ ["staff", "manager", "owner"].contains($0.role) }) else {
            throw SupabaseAuthError.invalidResponse
        }
        return rows
    }

    private func send(path: String, method: String, body: [String: String]) async throws -> SupabaseSession {
        var request = makeRequest(path: path, method: method)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        try validate(response: response, data: data)
        return try JSONDecoder().decode(SupabaseSession.self, from: data)
    }

    /// Joins the project URL and a path that may carry a query string. Don't use
    /// `URL.appending(path:)`: it escapes "?" to "%3F", which turned every auth and
    /// REST call into a 404 ("/auth/v1/token%3Fgrant_type=password").
    static func url(base: URL, path: String) -> URL {
        var root = base.absoluteString
        while root.hasSuffix("/") { root.removeLast() }
        return URL(string: root + (path.hasPrefix("/") ? path : "/" + path))!
    }

    private func makeRequest(path: String, method: String, accessToken: String? = nil) -> URLRequest {
        var request = URLRequest(url: Self.url(base: baseURL, path: path))
        request.httpMethod = method
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let accessToken { request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization") }
        return request
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw SupabaseAuthError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            let message = (object?["message"] as? String) ?? (object?["msg"] as? String) ?? ""
            throw SupabaseAuthError.http(http.statusCode, message)
        }
    }
}

/// Keychain-backed session storage. Passwords are never persisted.
struct SupabaseSessionVault {
    private let service = "com.collective.vision.supabase.session"
    private let account = "current-session"

    func save(_ session: SupabaseSession) throws {
        let data = try JSONEncoder().encode(session)
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(base as CFDictionary)
        var query = base
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }

    func load() throws -> SupabaseSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return try JSONDecoder().decode(SupabaseSession.self, from: data)
    }

    func clear() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}
