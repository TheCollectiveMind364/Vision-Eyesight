import Foundation
import CryptoKit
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

        XCTAssertEqual(heartbeat.nodeId, "iphone-primary")
        XCTAssertEqual(heartbeat.role, .primaryAdmin)
        XCTAssertEqual(heartbeat.status, "active")
        XCTAssertEqual(heartbeat.lastSeenAt, "2026-12-06T02:00:00+00:00")
    }

    func testInboxMessageDecodesCanonicalEnvelopeWithoutLosingPayload() throws {
        let payload = """
        {
          "status": "received",
          "envelope": {
            "message_id": "msg-123",
            "sender_node_id": "iphone-primary",
            "recipient_node_id": "android-secondary",
            "payload": { "kind": "text", "body": "hello", "count": 2, "enabled": true }
          }
        }
        """
        let decoder = JSONDecoder()
        let message = try decoder.decode(HiveInboxMessage.self, from: Data(payload.utf8))

        XCTAssertEqual(message.id, "msg-123")
        XCTAssertEqual(message.status, "received")
        guard case .object(let body)? = message.envelope["payload"] else {
            return XCTFail("Expected a structured JSON payload")
        }
        XCTAssertEqual(body["body"], .string("hello"))
        XCTAssertEqual(body["enabled"], .bool(true))
        XCTAssertEqual(body["count"], .number(2))
    }

    func testEd25519AcknowledgementMatchesSharedProtocolFixture() throws {
        let acknowledgement = [
            "ack_id": "11111111-1111-4111-8111-111111111111",
            "message_id": "22222222-2222-4222-8222-222222222222",
            "node_id": "android-secondary",
            "status": "processed",
            "created_at": "2026-12-06T03:00:00+00:00",
        ]
        let canonical = try JSONSerialization.data(
            withJSONObject: acknowledgement,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        let expected = "{\"ack_id\":\"11111111-1111-4111-8111-111111111111\",\"created_at\":\"2026-12-06T03:00:00+00:00\",\"message_id\":\"22222222-2222-4222-8222-222222222222\",\"node_id\":\"android-secondary\",\"status\":\"processed\"}"
        XCTAssertEqual(String(data: canonical, encoding: .utf8), expected)

        let seed = try XCTUnwrap(Data(base64Encoded: "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8="))
        let privateKey = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
        XCTAssertEqual(
            privateKey.publicKey.rawRepresentation.base64EncodedString(),
            "A6EHv/POEL4dcN0Y50vAmWfk1jCbpQ1fHdyGZBJVMbg="
        )

        let generatedSignature = try privateKey.signature(for: canonical)
        XCTAssertTrue(privateKey.publicKey.isValidSignature(generatedSignature, for: canonical))

        let pythonSignature = try XCTUnwrap(Data(base64Encoded:
            "ATX1bShf/dQD/mrvcsVu/M+3GwbboynziYLs1PzEMSWX0N+6sX9OtgTk1OkZFq2D434WfgjWGLMZbrtT3rlpBw=="
        ))
        XCTAssertTrue(privateKey.publicKey.isValidSignature(pythonSignature, for: canonical))
    }

    func testRetryClassifierQueuesOnlyTransientFailures() {
        XCTAssertTrue(isRetryableHiveSendError(URLError(.notConnectedToInternet)))
        XCTAssertTrue(isRetryableHiveSendError(HiveNodeClientError.httpStatus(503, "unavailable")))
        XCTAssertTrue(isRetryableHiveSendError(HiveNodeClientError.httpStatus(429, "rate limited")))
        XCTAssertFalse(isRetryableHiveSendError(HiveNodeClientError.httpStatus(422, "invalid signature")))
        XCTAssertFalse(isRetryableHiveSendError(HiveNodeClientError.httpStatus(401, "invalid token")))
    }

    func testSignedMessagePayloadHashMatchesProtocolFixture() throws {
        let payload: [String: Any] = [
            "schema": "collective.message.text.v1",
            "data": ["body": "hello"]
        ]
        let canonical = try JSONSerialization.data(
            withJSONObject: payload,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        XCTAssertEqual(
            String(data: canonical, encoding: .utf8),
            "{\"data\":{\"body\":\"hello\"},\"schema\":\"collective.message.text.v1\"}"
        )
        let digest = SHA256.hash(data: canonical).map { String(format: "%02x", $0) }.joined()
        XCTAssertEqual(digest, "5a238e9404c6309387140d4ebf7914dc129d77982dd46366c130baca6557805e")
    }

    func testInboxResponseDecodesContinuationCursor() throws {
        let payload = """
        {
          "node_id": "android-secondary",
          "messages": [],
          "next_cursor": "eyJjdXJzb3IiOiJ2MSJ9"
        }
        """
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(HiveInboxResponse.self, from: Data(payload.utf8))

        XCTAssertEqual(response.nodeId, "android-secondary")
        XCTAssertEqual(response.messages.count, 0)
        XCTAssertEqual(response.nextCursor, "eyJjdXJzb3IiOiJ2MSJ9")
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
