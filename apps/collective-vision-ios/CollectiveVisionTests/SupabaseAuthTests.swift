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
          "expires_at": 2_000_000_000,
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
}
