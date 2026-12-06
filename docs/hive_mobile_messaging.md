# Hive mobile signed messaging

Both mobile clients now support a signed outbound v1 event message through the authenticated `POST /v1/messages` endpoint.

## Envelope contract

- Protocol version: `1.0`
- Message type: `event`
- Sender: the authenticated local node ID
- Recipient: an explicitly entered recipient node ID
- Policy revision: `1`
- Scope: `messages`
- Payload schema: `collective.message.text.v1`
- Payload: `{"schema":"collective.message.text.v1","data":{"body":"..."}}`
- Expiration: five minutes after creation
- Signature: Ed25519 over canonical JSON with sorted keys and no insignificant whitespace
- Payload digest: lowercase SHA-256 hex over the same canonical JSON representation of the payload

The server independently checks the JSON schema, sender signature, active sender and recipient, same-tenant routing, scope capabilities, policy revision, payload digest, timestamp/expiry, and message-ID idempotency.

## Authorization prerequisites

The sender and recipient must both be active nodes in the same tenant, and both registry entries must include the `messages` capability. The sender's configured public key must match the device signing key. A message is not proof of a live device connection until a real device successfully submits it and the recipient retrieves and acknowledges it.

## Current delivery boundary

Outbound mobile submission and inbound paginated inbox retrieval are implemented. Transient network failures are now persisted in an encrypted Android Keystore-backed outbox and an iOS Keychain outbox. The clients retry queued messages after a successful heartbeat and remove them only after the server accepts the submission. Permanent HTTP 4xx responses are not queued. Queued messages are explicitly shown as waiting, never as delivered. Clearing a device's credentials also clears its local unsent outbox.

Authenticated enrollment, server-side lease management for multi-worker dispatch, backup/restore rehearsal, and a physical-device round trip remain outstanding.

No production secrets, registry entries, Render settings, or paid infrastructure are changed by this code.
