import Foundation
import XCTest
@testable import CollectiveVision

final class HiveNodeClientTests: XCTestCase {
    func testHeartbeatDecodesTrustedServerRoleAndTimestamp() throws {
        let payload = """
        {
          "node_id": "iphone-primary",
          "role": "primary_admin",
          "status": "active",
          "last_seen_at": "2026-12-06T02:00:00+00:00"
        }
        """
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let heartbeat = try decoder.decode(HiveHeartbeat.self, from: Data(payload.utf8))

        XCTAssertEqual(heartbeat.nodeID, "iphone-primary")
        XCTAssertEqual(heartbeat.role, .primaryAdmin)
        XCTAssertEqual(heartbeat.status, "active")
        XCTAssertEqual(heartbeat.lastSeenAt, "2026-12-06T02:00:00+00:00")
    }

    func testAdminNodeStatusDecodesWithoutCredentialMaterial() throws {
        let payload = """
        {
          "node_id": "android-secondary",
          "role": "secondary",
          "status": "active",
          "capabilities": ["messages", "node_status"],
          "key_fingerprint": "0123456789abcdef",
          "approved_at": null,
          "last_seen_at": null
        }
        """
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let node = try decoder.decode(HiveNodeStatus.self, from: Data(payload.utf8))

        XCTAssertEqual(node.id, "android-secondary")
        XCTAssertEqual(node.role, .secondary)
        XCTAssertEqual(node.capabilities, ["messages", "node_status"])
        XCTAssertNil(node.lastSeenAt)
    }
}
