# Hive Gateway Simulator v1

**Status:** Local protocol simulator; not production-ready and not network-accessible.
**Workstream:** The Collective Hive only. Robbie's separate application is not an integration target.

## Implemented

- In-memory node enrollment with explicit pending, active approval, and revocation states.
- Local SQLite message and audit store. A file path persists local test data; the default in-memory database is temporary.
- Active-state, tenant, capability/scope, protocol-version, expiry, and message-type checks.
- Idempotent ingestion: identical repeated message IDs return the prior status; changed content under an existing ID is rejected.
- Recipient-only acknowledgements, distinct from gateway receipt.
- Synthetic two-node tests for tenant isolation, revocation, expiry, replay, duplicates, and command rejection.

## Deliberate limitations

This is a deterministic local simulator, not a hosted Brain. The registry is in memory; there is no network listener, TLS/mTLS, cryptographic node proof, key enrollment/rotation, production queue, rate limiting, distributed locking, or production policy service. SQLite is for local testing, not a production multi-node broker. The simulator does not execute task proposals or mutate business records.

Place a future gateway behind reviewed authenticated transport and a trusted identity/tenant registry before any real app connects. Do not send customer, health, biometric, financial, camera, or live inventory data to this simulator. Synthetic data only.

## Run locally

    python -m unittest discover -s tests -p 'test_hive_gateway.py' -v
    python -m unittest discover -s tests -p 'test_hive_schemas.py' -v

## Next engineering gates

1. Validate full envelope fixtures against the normative JSON Schema in the gateway test path.
2. Add signed node credentials and reviewed mutual-authentication transport.
3. Add bounded retry/backoff and durable outbox/inbox semantics.
4. Add policy revisions, key rotation/revocation propagation, and operational metrics.
5. Threat-model and independently review before any hosted pilot.
