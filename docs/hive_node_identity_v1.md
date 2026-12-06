# Hive Node Identity v1

**Status:** Local Ed25519 identity proof-of-concept. Not a production identity service.
**Scope:** The Collective Hive only. Robbie's application remains separate and is not an integration target.

## Identity model

- Every enrolled node presents an Ed25519 public key during registration.
- The registry pins that public key and records its SHA-256 fingerprint.
- A trusted operator explicitly approves the pending registration.
- The node signs the canonical JSON envelope (sorted keys, compact separators, UTF-8; the signature field is excluded).
- The gateway verifies the signature against the sender's pinned public key before accepting the message.
- Revocation blocks future messages from that node.

The helper can generate demo keypairs and sign synthetic envelopes. Private keys are returned to the caller and are never stored by the registry or gateway. Never commit private keys or use the demo helper as a production key-management solution.

## Security tests

CI verifies valid signed exchange, missing signature rejection, payload tampering rejection, signature from a different node rejection, plus the existing tenant, expiry, revocation, replay, idempotency, and acknowledgement tests.

## Explicit limits

This does not provide TLS/mTLS, secure key provisioning, hardware-backed key storage, key rotation, revocation distribution, operator authentication, production secrets management, or a public network listener. A public-key fingerprint is an integrity identifier, not proof that the enrollment request itself is trustworthy. Registration and approval must move behind a separately reviewed administrative trust process before deployment.

Do not connect real devices or transmit customer, health, biometric, financial, camera, or live inventory data. Synthetic test data only.
