# Hive Reliable Delivery v1

## Purpose

This layer adds a durable outbound queue between the existing signed Hive
message envelope and a future transport adapter. It supports intermittent
connectivity without treating a local queue write as proof of remote delivery.

## Delivery lifecycle

- `queued`: persisted and waiting for a transport attempt.
- `in_flight`: leased to one worker; an expired lease can be reclaimed after
  a worker crash.
- `delivered`: the supplied transport adapter returned successfully. This is
  transport-level delivery, not proof that the receiving app processed it.
- `dead_letter`: retry limit reached; an operator must inspect and explicitly
  replay or resolve it.
- `expired`: the signed envelope expired before it could be sent.

Retries use bounded exponential backoff. Duplicate message IDs with identical
content are idempotent; reuse of an ID with changed content is rejected.
Queue state survives process restarts when a file-backed SQLite database is
used.

## Transport boundary

`DurableDeliveryQueue.deliver_once(send)` accepts a caller-provided adapter
that sends an envelope to a recipient. The queue itself opens no sockets,
listens on no port, and does not claim that two phones are connected. A future
production adapter must provide authenticated TLS, preferably mutual TLS,
validate certificate trust and node identity binding, enforce request-size and
rate limits, and report transport failures by raising an exception.

The sender's Ed25519 signature remains mandatory end-to-end. A transport
success must not be confused with the recipient's signed application-level
acknowledgement. The existing simulator acknowledgement remains local-only;
a later protocol revision must define and verify signed acknowledgement
envelopes before remote processing status can be trusted.

## Operational and security boundaries

- Store the SQLite database on protected persistent storage with restrictive
  file permissions and backups.
- Do not put private signing keys in this queue or in source control.
- Keep enrollment approval and revocation in the trusted registry.
- Do not automatically execute task proposals or business mutations.
- Dead-letter replay must preserve the original message ID only when replaying
  the exact original bytes; changed content requires a new ID and signature.
- This is a local reliability component, not a deployed service or a complete
  internet transport. No Robbie project or source is involved.
