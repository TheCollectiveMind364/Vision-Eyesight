# Hive mobile signing identities

Both mobile Hive clients now create an Ed25519 signing identity locally and can sign recipient acknowledgements.

## Key storage

- iOS stores the 32-byte Ed25519 private-key seed in the iOS Keychain with device-only accessibility.
- Android encrypts the 32-byte private-key seed with AES-GCM using an Android Keystore key. The encrypted seed and public key are stored in app-private preferences.
- The public key is safe to display and provision. The private key must never be copied into Render settings, Git, logs, screenshots, or chat.
- Clearing saved Hive credentials also deletes the local signing identity. Reinstalling or clearing app data can require a new public-key registration.

## Provisioning requirement

Each app displays its public key after credentials are configured. The server's trusted node registry must contain the exact matching base64 Ed25519 public key for that node ID. Until the server registry is updated to match, signed acknowledgements will be rejected. This is intentional fail-closed behavior.

The current registry is provisioned from server configuration. Updating that configuration requires the owner to change the relevant Render environment setting and allow the service to restart. Do not put private keys or bearer tokens in repository files.

## Node lifecycle audit

Node registration, approval, and revocation are recorded in the durable `hive_v1_audit` table. Approval and revocation events identify the authenticated primary-admin node in the `actor` field and include the affected node ID, tenant, role, resulting status, and public-key fingerprint in the event detail. Heartbeats are intentionally not written to this audit stream; the current last-seen timestamp remains on the node record.

## Primary-admin approval

The service now supports `POST /v1/admin/nodes/{node_id}/approve` and `POST /v1/admin/nodes/{node_id}/revoke`. Both require the authenticated primary-admin node ID in `X-Hive-Node-ID` and its bearer token. The admin can only approve or revoke secondary nodes in the same tenant; the primary-admin identity cannot revoke itself or be replaced through these routes.

To stage a secondary node for manual approval, include `"approval_required": true` in that node's owner-managed `HIVE_NODES_JSON` entry. Its matching bearer token must also be present in `HIVE_NODE_TOKENS_JSON`. The node remains pending and cannot heartbeat, send, receive, or acknowledge until the primary admin approves it. Existing configurations without this flag retain their current trusted environment-provisioned behavior.

The primary-admin node itself must be provisioned active out-of-band and cannot be marked `approval_required`; this prevents a tenant from booting with no administrator able to approve nodes. This is an admin approval control for owner-provisioned pending nodes, not yet a self-service enrollment endpoint. New-node enrollment requests and safe one-time credential issuance remain outstanding.

## Signing contract

The clients sign the UTF-8 canonical JSON representation of the acknowledgement with sorted keys and no insignificant whitespace. A shared deterministic fixture in `schemas/hive/acknowledgement-signing-fixture.json` is verified by Python, Swift, and Kotlin tests to guard cross-platform interoperability. CryptoKit may randomize valid Ed25519 signature bytes, so iOS tests verify signatures and public-key interoperability instead of expecting one fixed signature output.

An acknowledgement includes `ack_id`, `message_id`, `node_id`, `status`, and `created_at`; the detached Ed25519 signature is sent as `signature`. The server separately verifies the signature, active-node status, recipient authorization, timestamp window, and idempotency before changing message state.
