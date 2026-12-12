# Collective Vision — Data Migration and Reconciliation

## Current state

The Android and iOS inventory clients now have local inventory models and persistence. The Hive service has a staging API, but the mobile clients are not yet connected to a shared production database. No production inventory export or external device database has been imported by the current pull requests.

This document defines the safe path for consolidating existing records once the source export is available. It does not claim that data migration is complete.

## Accepted source formats

Use an export produced by the source application or its supported backup mechanism:
- JSON or CSV inventory export with an explicit schema/version.
- SQLite database export plus schema and table list.
- A documented application backup containing the inventory database and audit records.

Do not copy secrets, app signing keys, Keychain/Keystore files, manager PIN verifiers, OAuth tokens, or unrelated personal device data. Manager authentication must be re-enrolled through the approved device workflow.

## Data to preserve

| Entity | Required fields / considerations |
|---|---|
| Product | Stable source ID, name, SKU, barcode, description, location, on-hand quantity, low-stock threshold, active/archive status |
| Stock movement | Stable movement ID, product ID, operation, before/after/delta, location, reason, actor, source, timestamp |
| Approval request | Request ID, product ID, submitted count, baseline count/version, requested delta, reason, submitter, timestamp, status |
| Approval decision | Request ID, manager identifier, decision, method, reason, timestamp; preserve whether it was an offline device PIN decision |
| Vendor delivery | Vendor, date/window, reference/PO, notes, HTTPS links, status |
| POS mapping | External item/variation/location IDs; treat as references, not authority to overwrite local stock |

## Required import procedure

1. Identify the source device/app/database and record its version and export time.
2. Create a read-only source backup. Record file size and SHA-256 hash.
3. Parse the export without modifying it. Record table/row counts and schema version.
4. Map source IDs to canonical IDs while retaining source IDs as provenance fields.
5. Validate required fields, duplicate SKUs/barcodes, location mapping, numeric bounds, timezone-aware timestamps, and movement before/after arithmetic.
6. Reconcile current on-hand quantities against the latest valid movement sequence. Do not silently recalculate or overwrite a confirmed count.
7. Mark stale or unresolved approval requests for manual review. Do not auto-approve them during import.
8. Produce a dry-run report with created, matched, unchanged, conflicted, rejected, and skipped counts.
9. Obtain owner/management approval for the dry-run report and the destination.
10. Back up the destination, apply the import transactionally, and verify row counts, balances, audit continuity, and duplicate handling.
11. Keep the source backup unchanged and document rollback instructions.

## Conflict rules

- SKU and barcode matches are suggestions; if they point to different products, stop that row for review.
- A source count never overwrites a newer confirmed destination count without an explicit reconciliation decision.
- Preserve original movement and approval records. Corrections are compensating entries, not destructive edits.
- Keep source timestamps and timezone offsets; do not invent missing timestamps.
- Do not merge two different physical locations into one stock balance.
- Never treat a local manager PIN label as proof of an organization-wide role.

## Destination limitation

At this milestone, the mobile inventory stores are device-local. A cross-device import/synchronization destination must be selected and implemented before consolidating records from multiple phones into one authoritative inventory. The Hive staging service is not yet the production inventory database. Do not use its free-tier ephemeral SQLite store for authoritative stock.

## Completion evidence

A migration is complete only when the source backup/hash, schema mapping, dry-run report, approval record, import log, before/after row counts, balance reconciliation, and tested rollback procedure are retained.
