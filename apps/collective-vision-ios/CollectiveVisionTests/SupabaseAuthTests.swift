import XCTest
@testable import CollectiveVision

final class SupabaseAuthTests: XCTestCase {
    func testSessionDecodesSupabaseTokenPayloadAndRefreshDeadline() throws {
        let payload = """
        {
          "access_token": "access",
          "refresh_token": "refresh",
          "expires_in": 3600,
          "user": { "id": "123e4567-e89b-12d3-a456-426614174000", "email": "member@example.com" }
        }
        """.data(using: .utf8)!
        let session = try JSONDecoder().decode(SupabaseSession.self, from: payload)
        XCTAssertEqual(session.accessToken, "access")
        XCTAssertEqual(session.refreshToken, "refresh")
        XCTAssertEqual(session.user.email, "member@example.com")
        XCTAssertFalse(session.needsRefresh)
    }

    func testSessionCanBeEncodedForKeychainPersistence() throws {
        let payload = """
        {
          "access_token": "access",
          "refresh_token": "refresh",
          "expires_at": 2000000000,
          "user": { "id": "123e4567-e89b-12d3-a456-426614174000", "email": null }
        }
        """.data(using: .utf8)!
        let session = try JSONDecoder().decode(SupabaseSession.self, from: payload)
        let roundTrip = try JSONDecoder().decode(
            SupabaseSession.self,
            from: JSONEncoder().encode(session)
        )
        XCTAssertEqual(roundTrip, session)
    }

    // MARK: - URL building (regression: "?" was escaped to "%3F" and every call 404'd)

    func testAuthURLKeepsQueryString() {
        let base = URL(string: "https://example.supabase.co")!
        XCTAssertEqual(SupabaseAuthClient.url(base: base, path: "/auth/v1/token?grant_type=password").absoluteString,
                       "https://example.supabase.co/auth/v1/token?grant_type=password")
        XCTAssertEqual(SupabaseAuthClient.url(base: URL(string: "https://example.supabase.co/")!, path: "/rest/v1/x?a=1&b=2").query,
                       "a=1&b=2")
    }

    func testMembershipsAreFilteredToTheSignedInUser() {
        let user = UUID(uuidString: "DA9F5EBA-E31D-4F02-AE96-554D6AE373DA")!
        let path = SupabaseAuthClient.membershipsPath(for: user)
        XCTAssertTrue(path.contains("user_id=eq.da9f5eba-e31d-4f02-ae96-554d6ae373da"))
        XCTAssertTrue(path.contains("active=eq.true"))
        XCTAssertTrue(path.contains("tenants(name)"))
    }

    func testMembershipDecodesEmbeddedBusinessName() throws {
        let payload = """
        [{"tenant_id":"a0000000-0000-4000-8000-00000000000a","role":"owner","active":true,"tenants":{"name":"TEST — Business A"}},
         {"tenant_id":"c0000000-0000-4000-8000-00000000000c","role":"staff","active":true,"tenants":null}]
        """.data(using: .utf8)!
        let rows = try JSONDecoder().decode([TenantMembership].self, from: payload)
        XCTAssertEqual(rows[0].displayName, "TEST — Business A")
        XCTAssertEqual(rows[0].roleLabel, "Owner")
        XCTAssertNil(rows[1].tenantName)
        XCTAssertTrue(rows[1].displayName.hasPrefix("Business c0000000"))
    }

    // MARK: - Active business selection (issue #70)

    private func membership(_ name: String, _ id: UUID = UUID(), active: Bool = true) -> TenantMembership {
        TenantMembership(tenantId: id, role: "staff", active: active, tenantName: name)
    }

    func testNoMembershipsMeansNoBusiness() {
        XCTAssertEqual(ActiveBusinessResolution.resolve([], savedTenantId: nil), .none)
        XCTAssertEqual(ActiveBusinessResolution.resolve([membership("A", active: false)], savedTenantId: nil), .none)
    }

    func testSingleMembershipIsChosenAutomatically() {
        let a = membership("A")
        XCTAssertEqual(ActiveBusinessResolution.resolve([a], savedTenantId: nil), .selected(a))
    }

    func testSeveralMembershipsRequireAnExplicitChoice() {
        let b = membership("B"), a = membership("A")
        XCTAssertEqual(ActiveBusinessResolution.resolve([b, a], savedTenantId: nil), .needsChoice([a, b]))
    }

    func testSavedChoiceIsHonoredOnlyWhileStillAMember() {
        let a = membership("A"), b = membership("B")
        XCTAssertEqual(ActiveBusinessResolution.resolve([a, b], savedTenantId: b.tenantId), .selected(b))
        XCTAssertEqual(ActiveBusinessResolution.resolve([a, b], savedTenantId: UUID()), .needsChoice([a, b]))
    }

    func testBusinessChoiceIsStoredPerUser() {
        let defaults = UserDefaults(suiteName: "ActiveBusinessStoreTests-\(UUID())")!
        let store = ActiveBusinessStore(defaults: defaults)
        let user1 = UUID(), user2 = UUID(), tenant = UUID()
        store.save(tenant, for: user1)
        XCTAssertEqual(store.load(for: user1), tenant)
        XCTAssertNil(store.load(for: user2))
        store.clear(for: user1)
        XCTAssertNil(store.load(for: user1))
    }
}
