# Collective Vision — Primary/Admin and Secondary Node Provisioning

## Purpose

This is the controlled first provisioning model for the unified Collective Vision Hive:

- Robbie's iPhone is the **Primary/Admin node**.
- The user's Android phone is a **Secondary node**.
- Render remains the always-on API and message gateway.

The mobile apps do not choose their own roles. The trusted Render service assigns roles from its private deployment configuration.

## Current API behavior

- `GET /healthz` reports service health without exposing node configuration.
- `POST /v1/nodes/{node_id}/heartbeat` accepts a heartbeat only from that active node's bearer token.
- `GET /v1/admin/nodes` returns sanitized node status only when called with the configured Primary/Admin node ID and its bearer token.
- `POST /v1/messages` and `GET /v1/nodes/{node_id}/inbox` retain the signed-envelope and per-node authentication checks.

The admin status response contains node IDs, roles, status, capabilities, public-key fingerprints, approval timestamps, and last-seen timestamps. It does not return public keys, bearer tokens, or private keys.

## Render environment configuration

Set these values in the Render service's Environment settings, never in Git:

### HIVE_NODES_JSON

Use a JSON array with one entry per approved node. Each entry contains:

- `node_id`: stable unique ID for that device.
- `tenant_id`: shared Collective Vision tenant identifier.
- `capabilities`: least-privilege scopes required by that node.
- `public_key_b64`: that device's Ed25519 public key, Base64 encoded.
- `role`: exactly `primary_admin` for the iPhone or `secondary` for Android.

Illustrative structure only — replace all values with newly generated, securely delivered credentials:

```json
[
  {
    "node_id": "iphone-primary",
    "tenant_id": "collective-vision",
    "capabilities": ["messages", "node_status"],
    "public_key_b64": "REPLACE_WITH_IPHONE_PUBLIC_KEY",
    "role": "primary_admin"
  },
  {
    "node_id": "android-secondary",
    "tenant_id": "collective-vision",
    "capabilities": ["messages", "node_status"],
    "public_key_b64": "REPLACE_WITH_ANDROID_PUBLIC_KEY",
    "role": "secondary"
  }
]
```

Only one Primary/Admin node is allowed per tenant by the registry.

### HIVE_NODE_TOKENS_JSON

A JSON object mapping each node ID to its own independently generated random bearer token of at least 32 characters:

```json
{
  "iphone-primary": "REPLACE_WITH_INDEPENDENT_IPHONE_TOKEN",
  "android-secondary": "REPLACE_WITH_INDEPENDENT_ANDROID_TOKEN"
}
```

Do not reuse tokens between devices. Do not send tokens or private keys in chat, commit them, include them in screenshots, or put them in the mobile app source.

### HIVE_DATABASE_PATH

The current default is `/tmp/hive-staging.sqlite3`, which is ephemeral on Render and is suitable only for disposable staging. Before relying on message history, audit history, or offline delivery across restarts, attach a persistent database and configure its mounted path. Do not represent ephemeral SQLite storage as durable production storage.

## Safe rollout order

1. Generate independent Ed25519 key pairs and random bearer tokens for both devices using a trusted local process.
2. Install each private signing key only in that device's protected key store; do not export the iPhone private key to Android.
3. Put public keys, node IDs, roles, and bearer tokens into Render's protected environment settings.
4. Verify the Render service health endpoint.
5. Verify each device can authenticate its own heartbeat.
6. Verify the iPhone Primary/Admin can see sanitized node status and the Android Secondary cannot access the admin endpoint.
7. Verify signed message delivery in both directions using non-sensitive test payloads.
8. Configure persistent storage and recovery/rotation procedures before production use.

## Current limitations

- This server-side role and heartbeat foundation does not itself enroll a physical iPhone or Android device.
- The mobile clients still need their platform-native Hive adapters, protected credential storage, and matching status screens.
- The existing bearer-token transport and Ed25519 envelope verification are separate controls; both must be implemented by each client.
- There is no public self-enrollment endpoint. Adding one requires a separately reviewed invitation/approval flow and operator authentication.
- The admin endpoint is read-only at this stage. It does not yet approve, revoke, or remotely control nodes.
- Render environment variables have not been provisioned by this change, and no physical two-device connection is claimed.
