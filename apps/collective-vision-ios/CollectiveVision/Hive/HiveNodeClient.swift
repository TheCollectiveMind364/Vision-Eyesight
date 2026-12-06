import Foundation
import CryptoKit
import Observation
import Security

struct HiveNodeCredentials: Codable, Equatable {
    let nodeID: String
    let bearerToken: String
}

enum HiveNodeRole: String, Decodable {
    case primaryAdmin = "primary_admin"
    case secondary
}

struct HiveHeartbeat: Decodable {
    let nodeId: String
    let role: HiveNodeRole
    let status: String
    let lastSeenAt: String
}

struct HiveNodeStatus: Decodable, Identifiable {
    let nodeId: String
    let role: HiveNodeRole
    let status: String
    let capabilities: [String]
    let keyFingerprint: String
    let approvedAt: String?
    let lastSeenAt: String?

    var id: String { nodeId }
}

enum HiveJSONValue: Decodable, Equatable, Sendable {
    case object([String: HiveJSONValue])
    case array([HiveJSONValue])
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null }
        else if let value = try? container.decode(Bool.self) { self = .bool(value) }
        else if let value = try? container.decode(Double.self) { self = .number(value) }
        else if let value = try? container.decode(String.self) { self = .string(value) }
        else if let value = try? container.decode([String: HiveJSONValue].self) { self = .object(value) }
        else if let value = try? container.decode([HiveJSONValue].self) { self = .array(value) }
        else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported Hive JSON value") }
    }
}

struct HiveInboxMessage: Decodable, Identifiable, Sendable {
    let envelope: [String: HiveJSONValue]
    let status: String
    var id: String {
        if case .string(let value)? = envelope["message_id"] { return value }
        return UUID().uuidString
    }
    var senderNodeID: String? {
        if case .string(let value)? = envelope["sender_node_id"] { return value }
        return nil
    }
    var scope: String? {
        if case .string(let value)? = envelope["scope"] { return value }
        return nil
    }
}

struct HiveInboxResponse: Decodable, Sendable {
    let nodeId: String
    let messages: [HiveInboxMessage]
    let nextCursor: String?
}
private struct HiveAdminNodeResponse: Decodable {
    let nodes: [HiveNodeStatus]
}

struct HiveAdminNodeActionResponse: Decodable, Sendable {
    let nodeId: String
    let role: String
    let status: String
    let approvedAt: String?
    let revokedAt: String?
}

enum HiveNodeClientError: LocalizedError {
    case invalidNodeID
    case invalidToken
    case invalidResponse
    case httpStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidNodeID: return "Enter the node ID assigned by the Hive administrator."
        case .invalidToken: return "Enter the bearer token provisioned for this iPhone."
        case .invalidResponse: return "The Hive server returned an unreadable response."
        case .httpStatus(let code, let detail):
            return "Hive request failed (HTTP \(code)): \(detail)"
        }
    }
}

/// Stores this device's node ID and bearer token in the iOS Keychain.
/// The token is never written to UserDefaults or app source.
struct HiveNodeCredentialStore {
    private let service = "com.collectivemind.vision.hive"
    private let account = "node-credentials"

    func save(_ credentials: HiveNodeCredentials) throws {
        let data = try JSONEncoder().encode(credentials)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let updateStatus = SecItemUpdate(
            query as CFDictionary,
            [kSecValueData as String: data] as CFDictionary
        )
        if updateStatus == errSecSuccess { return }
        guard updateStatus == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(updateStatus))
        }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let addStatus = SecItemAdd(item as CFDictionary, nil)
        if addStatus == errSecDuplicateItem {
            let retryStatus = SecItemUpdate(
                query as CFDictionary,
                [kSecValueData as String: data] as CFDictionary
            )
            guard retryStatus == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(retryStatus))
            }
        } else if addStatus != errSecSuccess {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(addStatus))
        }
    }

    func load() throws -> HiveNodeCredentials? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        query[kSecUseAuthenticationUI as String] = kSecUseAuthenticationUIFail
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return try JSONDecoder().decode(HiveNodeCredentials.self, from: data)
    }

    func delete() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}

struct HiveSigningKeyStore {
    private let service = "com.collectivemind.vision.hive"
    private let account = "node-signing-private-key"
    private let outboxAccount = "node-signed-outbox"

    #if DEBUG
    // Test-only injection avoids simulator Keychain entitlements in unit tests.
    // Production builds always load or create the device-bound Keychain key.
    private let testPrivateKey: Curve25519.Signing.PrivateKey?

    init(testPrivateKey: Curve25519.Signing.PrivateKey? = nil) {
        self.testPrivateKey = testPrivateKey
    }
    #else
    init() {}
    #endif

    func queuedMessages() throws -> [HiveQueuedMessage] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: outboxAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let data = result as? Data else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return try JSONDecoder().decode([HiveQueuedMessage].self, from: data)
    }

    func enqueueMessage(messageID: String, requestBody: Data) throws {
        var queue = try queuedMessages()
        let encoded = requestBody.base64EncodedString()
        if let existing = queue.first(where: { $0.messageID == messageID }) {
            guard existing.requestBodyBase64 == encoded else {
                throw HiveNodeClientError.invalidResponse
            }
            return
        }
        queue.append(HiveQueuedMessage(messageID: messageID, requestBodyBase64: encoded))
        try saveQueue(queue)
    }

    func removeQueuedMessage(messageID: String) throws {
        try saveQueue(queuedMessages().filter { $0.messageID != messageID })
    }

    func clearOutbox() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: outboxAccount
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    private func saveQueue(_ queue: [HiveQueuedMessage]) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: outboxAccount
        ]
        if queue.isEmpty {
            let deleteStatus = SecItemDelete(query as CFDictionary)
            guard deleteStatus == errSecSuccess || deleteStatus == errSecItemNotFound else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(deleteStatus))
            }
            return
        }
        let data = try JSONEncoder().encode(queue)
        let status = SecItemUpdate(
            query as CFDictionary,
            [kSecValueData as String: data] as CFDictionary
        )
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(item as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(addStatus))
            }
        } else if status != errSecSuccess {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    func publicKeyBase64() throws -> String {
        try loadOrCreateKey().publicKey.rawRepresentation.base64EncodedString()
    }

    func createSignedAcknowledgementEnvelope(
        senderNodeID: String,
        recipientNodeID: String,
        messageID: String,
        scope: String,
        status: String
    ) throws -> [String: Any] {
        guard !senderNodeID.isEmpty, !recipientNodeID.isEmpty,
              UUID(uuidString: messageID) != nil,
              status == "processed" || status == "rejected" else {
            throw HiveNodeClientError.invalidResponse
        }
        let now = Date()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = formatter.string(from: now)
        let payload: [String: Any] = [
            "schema": "collective.hive.acknowledgement.v1",
            "data": ["message_id": messageID]
        ]
        let payloadBytes = try JSONSerialization.data(
            withJSONObject: payload,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        let payloadHash = SHA256.hash(data: payloadBytes)
            .map { String(format: "%02x", $0) }.joined()
        let envelope: [String: Any] = [
            "protocol_version": "1.0",
            "message_id": UUID().uuidString.lowercased(),
            "message_type": "ack",
            "sender_node_id": senderNodeID,
            "recipient_node_id": recipientNodeID,
            "created_at": timestamp,
            "expires_at": formatter.string(from: now.addingTimeInterval(300)),
            "correlation_id": messageID,
            "policy_revision": 1,
            "scope": scope,
            "priority": "normal",
            "payload_sha256": payloadHash,
            "payload": payload,
            "acknowledgement": [
                "status": status,
                "recorded_at": timestamp
            ]
        ]
        let key = try loadOrCreateKey()
        let canonical = try JSONSerialization.data(
            withJSONObject: envelope,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        var signed = envelope
        signed["signature"] = try key.signature(for: canonical).base64EncodedString()
        return signed
    }

    func createSignedMessageEnvelope(
        senderNodeID: String,
        recipientNodeID: String,
        scope: String,
        payloadSchema: String,
        data: [String: Any]
    ) throws -> [String: Any] {
        guard !senderNodeID.isEmpty, !recipientNodeID.isEmpty,
              scope.range(of: "^[a-z][a-z0-9._:-]{1,63}$", options: .regularExpression) != nil,
              !payloadSchema.isEmpty, payloadSchema.count <= 160 else {
            throw HiveNodeClientError.invalidResponse
        }
        let payload: [String: Any] = ["schema": payloadSchema, "data": data]
        let payloadBytes = try JSONSerialization.data(
            withJSONObject: payload,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        let payloadHash = SHA256.hash(data: payloadBytes)
            .map { String(format: "%02x", $0) }.joined()
        let now = Date()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let envelope: [String: Any] = [
            "protocol_version": "1.0",
            "message_id": UUID().uuidString.lowercased(),
            "message_type": "event",
            "sender_node_id": senderNodeID,
            "recipient_node_id": recipientNodeID,
            "created_at": formatter.string(from: now),
            "expires_at": formatter.string(from: now.addingTimeInterval(300)),
            "correlation_id": UUID().uuidString.lowercased(),
            "policy_revision": 1,
            "scope": scope,
            "priority": "normal",
            "payload_sha256": payloadHash,
            "payload": payload
        ]
        let key = try loadOrCreateKey()
        let canonical = try JSONSerialization.data(
            withJSONObject: envelope,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        var signed = envelope
        signed["signature"] = try key.signature(for: canonical).base64EncodedString()
        return signed
    }

    func delete() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    private func loadOrCreateKey() throws -> Curve25519.Signing.PrivateKey {
        #if DEBUG
        if let testPrivateKey { return testPrivateKey }
        #endif
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data {
            return try Curve25519.Signing.PrivateKey(rawRepresentation: data)
        }
        guard status == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }

        let generated = Curve25519.Signing.PrivateKey()
        var item = query
        item.removeValue(forKey: kSecReturnData as String)
        item.removeValue(forKey: kSecMatchLimit as String)
        item[kSecValueData as String] = generated.rawRepresentation
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let addStatus = SecItemAdd(item as CFDictionary, nil)
        if addStatus == errSecDuplicateItem {
            return try loadOrCreateKey()
        }
        guard addStatus == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(addStatus))
        }
        return generated
    }
}

struct HiveQueuedMessage: Codable, Sendable {
    let messageID: String
    let requestBodyBase64: String
}

struct HiveAcknowledgementResponse: Decodable, Sendable {
    let ackId: String
    let messageId: String
    let status: String
    let duplicate: String
}

struct HiveMessageSubmitResponse: Decodable, Sendable {
    let messageId: String
    let status: String
    let duplicate: String
}

struct HiveNodeClient {
    let baseURL: URL
    let session: URLSession

    init(
        baseURL: URL = URL(string: "https://collective-hive-staging.onrender.com")!,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    func heartbeat(credentials: HiveNodeCredentials) async throws -> HiveHeartbeat {
        let url = baseURL.appendingPathComponent("v1/nodes/\(credentials.nodeID)/heartbeat")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        return try await send(request, as: HiveHeartbeat.self)
    }

    func inbox(
        credentials: HiveNodeCredentials,
        limit: Int = 50,
        cursor: String? = nil
    ) async throws -> HiveInboxResponse {
        guard (1...100).contains(limit) else { throw HiveNodeClientError.invalidResponse }
        let nodeID = credentials.nodeID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? credentials.nodeID
        let base = baseURL.appendingPathComponent("v1/nodes/\(nodeID)/inbox")
        var components = URLComponents(url: base, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "limit", value: String(limit))]
        if let cursor { components?.queryItems?.append(URLQueryItem(name: "cursor", value: cursor)) }
        guard let url = components?.url else { throw HiveNodeClientError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        let response = try await send(request, as: HiveInboxResponse.self)
        guard response.nodeId == credentials.nodeID else { throw HiveNodeClientError.invalidResponse }
        return response
    }

    func submitMessage(
        credentials: HiveNodeCredentials,
        requestBody: Data
    ) async throws -> HiveMessageSubmitResponse {
        let url = baseURL.appendingPathComponent("v1/messages")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = requestBody
        return try await send(request, as: HiveMessageSubmitResponse.self)
    }

    func acknowledge(
        credentials: HiveNodeCredentials,
        acknowledgement: [String: Any]
    ) async throws -> HiveAcknowledgementResponse {
        let nodeID = credentials.nodeID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? credentials.nodeID
        let url = baseURL.appendingPathComponent("v1/nodes/\(nodeID)/acks")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(
            withJSONObject: ["envelope": acknowledgement],
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        return try await send(request, as: HiveAcknowledgementResponse.self)
    }

    func approveNode(
        credentials: HiveNodeCredentials,
        nodeID: String
    ) async throws -> HiveAdminNodeActionResponse {
        let safeNodeID = nodeID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? nodeID
        let url = baseURL.appendingPathComponent("v1/admin/nodes/\(safeNodeID)/approve")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        request.setValue(credentials.nodeID, forHTTPHeaderField: "X-Hive-Node-ID")
        return try await send(request, as: HiveAdminNodeActionResponse.self)
    }

    func revokeNode(
        credentials: HiveNodeCredentials,
        nodeID: String
    ) async throws -> HiveAdminNodeActionResponse {
        let safeNodeID = nodeID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? nodeID
        let url = baseURL.appendingPathComponent("v1/admin/nodes/\(safeNodeID)/revoke")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        request.setValue(credentials.nodeID, forHTTPHeaderField: "X-Hive-Node-ID")
        return try await send(request, as: HiveAdminNodeActionResponse.self)
    }

    func adminNodes(credentials: HiveNodeCredentials) async throws -> [HiveNodeStatus] {
        let url = baseURL.appendingPathComponent("v1/admin/nodes")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(credentials.bearerToken)", forHTTPHeaderField: "Authorization")
        request.setValue(credentials.nodeID, forHTTPHeaderField: "X-Hive-Node-ID")
        let response = try await send(request, as: HiveAdminNodeResponse.self)
        return response.nodes
    }

    private func send<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw HiveNodeClientError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONDecoder().decode([String: String].self, from: data)["detail"]) ?? "Request was rejected."
            throw HiveNodeClientError.httpStatus(http.statusCode, detail)
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(type, from: data)
    }
}

func isRetryableHiveSendError(_ error: Error) -> Bool {
    if error is URLError { return true }
    if let nodeError = error as? HiveNodeClientError,
       case .httpStatus(let code, _) = nodeError {
        return code == 408 || code == 429 || code >= 500
    }
    return false
}

@MainActor
@Observable
final class HiveNodeViewModel {
    var nodeIDInput = ""
    var recipientNodeIDInput = ""
    var messageBodyInput = ""
    private(set) var statusText = "This iPhone has not been configured as a Hive node."
    private(set) var roleText = "Not connected"
    private(set) var nodes: [HiveNodeStatus] = []
    private(set) var inboxMessages: [HiveInboxMessage] = []
    private(set) var inboxNextCursor: String?
    private(set) var signingPublicKeyBase64 = ""
    private(set) var isBusy = false
    private(set) var hasSavedCredentials = false
    private(set) var queuedMessageCount = 0

    private let store: HiveNodeCredentialStore
    private let signingKeyStore: HiveSigningKeyStore
    private let client: HiveNodeClient
    private var credentials: HiveNodeCredentials?

    init(
        store: HiveNodeCredentialStore = HiveNodeCredentialStore(),
        signingKeyStore: HiveSigningKeyStore = HiveSigningKeyStore(),
        client: HiveNodeClient = HiveNodeClient()
    ) {
        self.store = store
        self.signingKeyStore = signingKeyStore
        self.client = client
        do {
            if let saved = try store.load() {
                credentials = saved
                nodeIDInput = saved.nodeID
                hasSavedCredentials = true
                signingPublicKeyBase64 = try signingKeyStore.publicKeyBase64()
                queuedMessageCount = try signingKeyStore.queuedMessages().count
                statusText = "Credentials and signing identity are saved on this iPhone. Check the Hive connection."
            }
        } catch {
            statusText = "Saved Hive credentials could not be read from Keychain."
        }
    }

    func configure(token: String) async {
        let nodeID = nodeIDInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let bearerToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nodeID.isEmpty else { statusText = HiveNodeClientError.invalidNodeID.localizedDescription; return }
        guard !bearerToken.isEmpty else { statusText = HiveNodeClientError.invalidToken.localizedDescription; return }
        let value = HiveNodeCredentials(nodeID: nodeID, bearerToken: bearerToken)
        do {
            signingPublicKeyBase64 = try signingKeyStore.publicKeyBase64()
            try store.save(value)
            credentials = value
            hasSavedCredentials = true
            await refresh()
        } catch {
            statusText = "Could not securely save this iPhone's credentials: \(error.localizedDescription)"
        }
    }

    func refresh() async {
        guard let credentials else {
            statusText = "Enter the node ID and bearer token provisioned for this iPhone."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let heartbeat = try await client.heartbeat(credentials: credentials)
            roleText = heartbeat.role.rawValue == "primary_admin" ? "PRIMARY / ADMIN" : "SECONDARY"
            for queued in try signingKeyStore.queuedMessages() {
                guard let body = Data(base64Encoded: queued.requestBodyBase64) else { continue }
                do {
                    _ = try await client.submitMessage(credentials: credentials, requestBody: body)
                    try signingKeyStore.removeQueuedMessage(messageID: queued.messageID)
                } catch {
                    break
                }
            }
            queuedMessageCount = try signingKeyStore.queuedMessages().count
            if heartbeat.role == .primaryAdmin {
                nodes = try await client.adminNodes(credentials: credentials)
            } else {
                nodes = []
            }
            let inbox = try await client.inbox(credentials: credentials)
            inboxMessages = inbox.messages
            inboxNextCursor = inbox.nextCursor
            statusText = "Heartbeat accepted • \(heartbeat.status) • \(inboxMessages.count) pending message(s)"
        } catch {
            statusText = error.localizedDescription
            nodes = []
        }
    }

    func approveNode(nodeID: String) async {
        guard let credentials, roleText == "PRIMARY / ADMIN" else {
            statusText = "Only the primary admin can approve nodes."
            return
        }
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await client.approveNode(credentials: credentials, nodeID: nodeID)
            nodes = try await client.adminNodes(credentials: credentials)
            statusText = "Node \(result.nodeId) approved and active."
        } catch {
            statusText = "Node approval failed: \(error.localizedDescription)"
        }
    }

    func revokeNode(nodeID: String) async {
        guard let credentials, roleText == "PRIMARY / ADMIN" else {
            statusText = "Only the primary admin can revoke nodes."
            return
        }
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await client.revokeNode(credentials: credentials, nodeID: nodeID)
            nodes = try await client.adminNodes(credentials: credentials)
            statusText = "Node \(result.nodeId) revoked."
        } catch {
            statusText = "Node revocation failed: \(error.localizedDescription)"
        }
    }

    func loadMoreInbox() async {
        guard let credentials, let cursor = inboxNextCursor, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let page = try await client.inbox(credentials: credentials, cursor: cursor)
            inboxMessages.append(contentsOf: page.messages)
            inboxNextCursor = page.nextCursor
        } catch {
            statusText = "Could not load the next Hive inbox page: \(error.localizedDescription)"
        }
    }

    func sendMessage() async {
        guard let credentials else {
            statusText = "Configure this iPhone's Hive credentials before sending messages."
            return
        }
        let recipient = recipientNodeIDInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = messageBodyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !recipient.isEmpty, !body.isEmpty else {
            statusText = "Enter a recipient node ID and message."
            return
        }
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let envelope = try signingKeyStore.createSignedMessageEnvelope(
                senderNodeID: credentials.nodeID,
                recipientNodeID: recipient,
                scope: "messages",
                payloadSchema: "collective.message.text.v1",
                data: ["body": body]
            )
            guard envelope["sender_node_id"] as? String == credentials.nodeID else {
                throw HiveNodeClientError.invalidResponse
            }
            let requestBody = try JSONSerialization.data(
                withJSONObject: ["envelope": envelope],
                options: [.sortedKeys, .withoutEscapingSlashes]
            )
            do {
                let response = try await client.submitMessage(credentials: credentials, requestBody: requestBody)
                messageBodyInput = ""
                statusText = "Message \(response.messageId) accepted by Hive as \(response.status)."
            } catch {
                if isRetryableHiveSendError(error) {
                    let messageID = envelope["message_id"] as? String ?? UUID().uuidString
                    try signingKeyStore.enqueueMessage(messageID: messageID, requestBody: requestBody)
                    queuedMessageCount = try signingKeyStore.queuedMessages().count
                    messageBodyInput = ""
                    statusText = "Network unavailable. Message saved in the encrypted Keychain outbox; it has NOT been delivered and will retry on the next check-in."
                } else {
                    throw error
                }
            }
        } catch {
            statusText = "Hive message submission failed: \(error.localizedDescription)"
        }
    }

    func acknowledge(message: HiveInboxMessage, status: String) async {
        guard let credentials else {
            statusText = "Configure this iPhone's Hive credentials before acknowledging messages."
            return
        }
        guard status == "processed" || status == "rejected" else {
            statusText = "Unsupported acknowledgement status."
            return
        }
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            guard let senderNodeID = message.senderNodeID else {
                throw HiveNodeClientError.invalidResponse
            }
            let signed = try signingKeyStore.createSignedAcknowledgementEnvelope(
                senderNodeID: credentials.nodeID,
                recipientNodeID: senderNodeID,
                messageID: message.id,
                scope: message.scope ?? "messages",
                status: status
            )
            let response = try await client.acknowledge(
                credentials: credentials,
                acknowledgement: signed
            )
            inboxMessages.removeAll { $0.id == message.id }
            statusText = "Message \(response.messageId) acknowledged as \(response.status)."
        } catch {
            statusText = "Hive acknowledgement failed: \(error.localizedDescription)"
        }
    }

    func forgetCredentials() {
        do {
            try signingKeyStore.clearOutbox()
            try store.delete()
            // Keep the registered device signing identity. Clearing a bearer
            // token or pending messages must not silently rotate the node key.
        } catch {
            statusText = "Hive credentials and outbox could not be cleared safely: \(error.localizedDescription)"
            return
        }
        credentials = nil
        hasSavedCredentials = false
        nodes = []
        inboxMessages = []
        inboxNextCursor = nil
        queuedMessageCount = 0
        roleText = "Not connected"
        statusText = "Hive credentials and unsent messages were cleared from Keychain. This iPhone's registered signing identity was retained."
    }
}
