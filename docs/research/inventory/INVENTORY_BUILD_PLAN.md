# Collective Vision Inventory — Build Plan and AI Agent Handoff

**Status:** proposed plan (research and recommendation). Not approved. Nothing here is implemented.
**Contributor:** grok (Ember research session)
**Date:** December 7, 2026
**Decision owners:** James Robert Berry and Robbie (equal co-final authorities, `docs/governance_and_operations.md`)
**Related documents:** `AGENTS.md`, `docs/AI_COLLABORATION_WORKFLOW.md`, `docs/manager-approval-auth-contract.md`, `docs/INVENTORY_GLASS_WORKFLOW.md`, `docs/hive_adapter_integration_guide_v1.md`, `docs/collective_vision_offline_connectivity_and_sync.md`, `docs/legal_compliance_and_authority_signoff.md`, `Ember/architecture/BOUNDARIES.md`, `docs/research/omni1/grok/EMBER_WHERE_SHE_LIVES.md`, `docs/research/omni1/grok/PRICING_3_TIER_SYSTEM.md`, PR #56, PR #57
**Labels used:** VERIFIED (source and date given), ESTIMATE, ASSUMPTION, OPINION — same as `docs/research/omni1/grok/`.

This file is additive. It does not replace any existing document. Where it disagrees with an existing file, the conflict is listed in section 9 for the humans to resolve.

## 1. Context (read this first)

1. Collective Vision helps food businesses (small shops up to plants like Ziegenfelder) count inventory with a phone app, and later Ray-Ban Meta glasses.
2. Ember is a persona plus a rules layer on top of a swappable model. She suggests counts from photos. She never records them.
3. A named, signed-in human confirms every count. Only that confirmation creates an inventory record.
4. Each business (tenant) has its own isolated data and keys. The Hive carries events and health only ("count recorded"), never quantities or photos.
5. First milestone: the Utah ice cream shop pilot (8 weeks free). Second: a Ziegenfelder one-plant, 90-day pilot.

## 2. NON-NEGOTIABLES (hard rules — a PR that breaks one must not be merged)

- **N1. AI never writes an approved record.** Model output goes only to a `suggestions` table. No AI or service role can insert into `inventory_movements`. Enforce with database grants and a trigger, not just UI.
- **N2. A named human approves.** Every record carries the authenticated user ID of the person who confirmed it, plus a second approver when policy requires it. A typed name or a local label is not an approver.
- **N3. Every count is audited.** Suggestion and record rows carry: photo/frame reference, model ID and version, prompt version, confidence, device, timestamp, approver, and the edit diff between suggested and approved value. Audit rows are append-only and hash-chained.
- **N4. Tenants are isolated.** Every tenant-owned row has `tenant_id` with row-level security forced on. Photos live under a per-tenant bucket or prefix, encrypted with a per-tenant key. No query, job, or dashboard reads across tenants.
- **N5. Hive carries events only, never quantities.** No counts, prices, photos, product names, or personal data in Hive payloads. Opaque IDs and hashes only (`docs/hive_adapter_integration_guide_v1.md`).
- **N6. Manual count always works.** If the model, the network, or the budget fails, staff can still count by hand or barcode.
- **N7. No secrets in the repo.** No API keys, tokens, private keys, connection strings, or real customer data in Git, issues, or PR text.
- **N8. Branch plus PR only; humans merge.** Use `ai/<agent>/inv-XX-short-name`. Never merge your own PR. Never force-push shared branches. Preserve existing files (`AGENTS.md` section 2).

## 3. Architecture summary

```mermaid
flowchart LR
  subgraph Device["Phone app (iOS first, Android parity)"]
    G[Glasses still photo via Meta DAT - later] --> P[Capture]
    C[Phone camera] --> P
    P --> B[On-device barcode / OCR + face blur + EXIF strip]
    B --> Q[Encrypted local queue]
    R[Review screen: named human confirms]
  end
  subgraph Tenant["Per-tenant boundary (RLS pool, or silo for Facility tier)"]
    S[(Photo bucket, per-tenant key)]
    API[Inventory API]
    W[Count Assist worker - Ember rules + pinned model]
    SUG[(suggestions - AI may insert)]
    APR[approve_count RPC - humans only]
    MOV[(inventory_movements - append-only)]
    AUD[(audit_log - hash chain)]
  end
  subgraph Ours["Our side - metadata only"]
    HIVE[Hive gateway: signed events]
    OPS[Health, budgets, kill switches]
  end
  M[Model API: primary + fallback, no-training terms]
  Q -->|signed upload URL| S
  Q --> API
  API --> W
  W --> M
  W --> SUG
  SUG --> R
  R --> APR
  APR --> MOV
  APR --> AUD
  API -. "event: count.recorded (IDs + hashes)" .-> HIVE
  AUD -. "daily signed head hash" .-> HIVE
  OPS -. "kill switch / budget flags" .-> API
```

Pipeline order (cheap and deterministic first): barcode/QR → OCR of label text → vision model count → human confirm. The model is never asked to identify what a barcode already identifies.

Recommended stack (OPINION, see the decision page for costs and sources): Supabase Postgres + Supabase Auth with forced RLS (pool) for Shop and Operator tiers; a dedicated Supabase project or Neon database (silo) for Facility tier; Cloudflare R2 for photos (per-tenant bucket); AWS KMS for per-tenant key wrapping; API and worker on Render (the Hive staging service already targets Render); Gemini Flash-class as primary vision model with a Gemini Pro-class or Claude Sonnet-class model as fallback and cross-check, chosen by an eval set before the pilot.

## 4. Glossary

| Term | Meaning in this plan |
|---|---|
| Ember | The Collective's AI persona and rules layer (`Ember/persona/`). Runs on a swappable model. Not a person, not an approver. |
| Count Assist | The worker that applies Ember's rules to a photo and returns a structured suggestion. Separate from the website chat service in `Ember/service/`. |
| Hive | The signed messaging layer (`hive_gateway/`, `schemas/hive/`). Carries events, acknowledgements, and health. Never the system of record. |
| Tenant | One customer business. Owns its locations, users, photos, suggestions, and records. Isolated from every other tenant. |
| Suggestion | A model output: product candidate(s), count, confidence, evidence. Has no effect on stock. |
| Confirmation | A signed-in staff member accepting or editing a suggestion and choosing the operation (set count, receive, deduct, transfer, correct). |
| Approval | A confirmation by a user with the approver role. Required above policy thresholds; a second, different approver for two-person rule cases. |
| Record | A row in `inventory_movements`, created only by the `approve_count` function from a human confirmation. Append-only; fixed by reversal, never by edit. |
| Audit anchor | The daily head hash of a tenant's audit chain, signed and sent as a Hive event so tampering is detectable without sharing data. |

## 5. Task list

**DECIDE** = human-only (James or Robbie). **BUILD** = any AI may claim it once its DECIDE dependencies are closed. Owner: unassigned (humans assign; any AI may claim). Code areas such as iOS, Android, or the backend are named in the task detail. They are not an assignment to an AI.

| ID | Title | Type | Phase | Depends on | Owner |
|---|---|---|---|---|---|
| INV-01 | Approve architecture and hosting accounts | DECIDE | Pilot | — | James / Robbie |
| INV-02 | Pick model vendors, sign DPAs, authorize Count Assist | DECIDE | Pilot | — | James / Robbie |
| INV-03 | Approval policy: roles, thresholds, two-person rule | DECIDE | Pilot | — | James / Robbie |
| INV-04 | Photo retention, face blur, employee notice | DECIDE | Pilot | — | James / Robbie |
| INV-05 | Utah pilot scope and success measures | DECIDE | Pilot | — | James / Robbie |
| INV-10 | Tenant schema, forced RLS, append-only records | BUILD | Pilot | INV-01, INV-03 | unassigned (humans assign; any AI may claim) |
| INV-11 | Audit hash chain and signed daily anchor | BUILD | Pilot | INV-10 | unassigned (humans assign; any AI may claim) |
| INV-12 | Real sign-in and tenant roles in the apps | BUILD | Pilot | INV-01, INV-10 | unassigned (humans assign; any AI may claim) |
| INV-13 | Photo capture, blur, upload to tenant bucket | BUILD | Pilot | INV-04, INV-10 | unassigned (humans assign; any AI may claim) |
| INV-14 | Barcode and OCR first, on device | BUILD | Pilot | — | unassigned (humans assign; any AI may claim) |
| INV-15 | Count Assist worker with pinned model | BUILD | Pilot | INV-02, INV-10 | unassigned (humans assign; any AI may claim) |
| INV-16 | Review and confirm screen | BUILD | Pilot | INV-12, INV-15 | unassigned (humans assign; any AI may claim) |
| INV-17 | Kill switches, budgets, rate limits, anomaly flags | BUILD | Pilot | INV-10, INV-15 | unassigned (humans assign; any AI may claim) |
| INV-18 | Offline queue and sync rules | BUILD | Pilot | INV-12, INV-13 | unassigned (humans assign; any AI may claim) |
| INV-19 | Hive inventory event types | BUILD | Pilot | INV-11 | unassigned (humans assign; any AI may claim) |
| INV-20 | Eval set and model upgrade gate | BUILD | Pilot | INV-02, INV-04, INV-15 | unassigned (humans assign; any AI may claim) |
| INV-21 | Move website Ember off deprecated model | BUILD | Pilot | INV-02 | unassigned (humans assign; any AI may claim) |
| INV-22 | Privacy notice and employee notice text | BUILD | Pilot | INV-04 | unassigned (humans assign; any AI may claim) |
| INV-30 | Ziegenfelder pilot scope and security packet | DECIDE | Later | INV-05 | James / Robbie |
| INV-31 | Silo tenant deployment for Facility tier | BUILD | Later | INV-30 | unassigned (humans assign; any AI may claim) |
| INV-32 | Two-person rule and lot fields (FSMA-ready) | BUILD | Later | INV-30 | unassigned (humans assign; any AI may claim) |
| INV-33 | Glasses still-photo capture via Meta DAT | BUILD | Later | PR #57 merged, INV-13 | unassigned (humans assign; any AI may claim) |
| INV-34 | SOC 2-lite controls and restore drill | BUILD | Later | INV-10 | unassigned (humans assign; any AI may claim) |
| INV-35 | Signed monthly inventory statement and CSV export | BUILD | Later | INV-11 | unassigned (humans assign; any AI may claim) |

### Task details

**INV-01 — Approve architecture and hosting accounts (DECIDE, Pilot).** Approve pool (RLS) for Shop/Operator and silo for Facility; Supabase + R2 + KMS + Render. Decide which human owns each vendor account and billing. Acceptance: decision recorded in `docs/OPEN_QUESTIONS_AND_DECISIONS.md` (additive) with date and approver.

**INV-02 — Model vendors, DPAs, Count Assist authorization (DECIDE, Pilot).** Pick primary and fallback vision models after a small bake-off (INV-20 v0). Accept each vendor's DPA and no-training terms; request zero data retention where offered. Authorize Count Assist as a separate service under Ember rules; this is a scope change to `Ember/architecture/BOUNDARIES.md` Phase 4, which today says app integration is not authorized. Acceptance: recorded decision naming model IDs (pinned versions), vendors, and retention setting.

**INV-03 — Approval policy (DECIDE, Pilot).** Confirm who can confirm (any signed-in staff) vs approve (manager role), thresholds (repo default: 10 units or 20 percent, `InventoryApprovalPolicy` in `apps/collective-vision-ios/CollectiveVision/Inventory/InventoryModels.swift`), and when a second distinct approver is required. Acceptance: recorded policy table per tier.

**INV-04 — Photo retention and people in frame (DECIDE, Pilot).** Recommended: blur faces on device before upload; raw photos deleted after 30 days; small evidence crops kept with the record for 13 months; no face recognition, ever; written notice to employees before the pilot; counsel review per `docs/legal_compliance_and_authority_signoff.md`. Acceptance: recorded retention schedule and approved notice text.

**INV-05 — Utah pilot scope (DECIDE, Pilot).** Which rooms and product groups, how many counts per week, and success measures (count time, accuracy vs a manual recount, staff opinion). Acceptance: one-page pilot plan approved.

**INV-10 — Tenant schema, forced RLS, append-only records (BUILD).** Paths: new `inventory_service/` and `inventory_service/migrations/` (proposed). Tables: `tenants`, `locations`, `memberships(user_id, tenant_id, role)`, `products`, `suggestions`, `confirmations`, `inventory_movements`, `audit_log`, `tenant_flags`. `ENABLE` and `FORCE ROW LEVEL SECURITY` on every tenant table; policies key on `tenant_id` from the user's membership. `REVOKE INSERT, UPDATE, DELETE` on `inventory_movements` and `audit_log` from all roles; only the `SECURITY DEFINER` function `approve_count()` inserts, and it checks `auth.uid()` is a human member with the right role, rejects the Count Assist service role, checks the stock version, and enforces thresholds. Acceptance: automated tests prove (a) the AI service role cannot insert a movement, (b) tenant A cannot read tenant B through any table, view, or function, (c) update and delete of movements fail, (d) approval above threshold without an approver fails.

**INV-11 — Audit hash chain and anchor (BUILD).** Each audit row stores `prev_hash` and `row_hash = sha256(prev_hash || canonical_json(row))`, per tenant. A daily job signs the head hash with an Ed25519 key (reuse the signing approach in `hive_gateway/identity.py`) and sends an `audit.anchor` Hive event. Acceptance: a verifier script detects any edited, deleted, or reordered row in a test fixture.

**INV-12 — Real sign-in and roles (BUILD).** Implement the online contract in `docs/manager-approval-auth-contract.md` with Supabase Auth. Keep offline PIN as a marked `offlinePIN` method that requires online re-review. Paths: `apps/collective-vision-ios/CollectiveVision/Inventory/`, `apps/collective-vision-android/app/src/main/java/com/collective/vision/inventory/`. Acceptance: approval records show a server-verified user ID; no password or long-lived token stored in plain app storage.

**INV-13 — Capture, blur, upload (BUILD).** Still photos only. On device: downscale to about 1.5 MP, strip EXIF location, blur detected faces (Apple Vision / ML Kit face detection — detection only, no recognition), then upload with a short-lived signed URL to the tenant's bucket. Acceptance: test images with faces arrive blurred; upload URL cannot write outside the tenant prefix.

**INV-14 — Barcode and OCR first (BUILD).** iOS already uses VisionKit `DataScannerViewController` (`BarcodeScannerView.swift`). Add label text OCR on device. Barcode match skips the model for identity. Acceptance: a barcode hit fills product identity with method `barcode` and confidence 1.0 for identity only (count still needs a human).

**INV-15 — Count Assist worker (BUILD).** Provider-agnostic adapter; model ID pinned (never `-latest` aliases or preview models in production); prompt files versioned in the repo; JSON-schema output (`product_candidates[]`, `count`, `confidence`, `hidden_stock_possible`, `evidence_boxes[]`); two independent passes, and disagreement marks the suggestion low confidence. Writes only to `suggestions`. Paths: proposed `Ember/count_assist/` (keep `Ember/service/server.js` as the website chat). Acceptance: contract tests with recorded fixtures; no network call in CI; the worker's DB role has no grant on `inventory_movements`.

**INV-16 — Review and confirm screen (BUILD).** Shows photo with boxes, suggested count, confidence, "may be hidden stock" flag, operation picker (set, receive, deduct, transfer, correct — `AGENTS.md` section 7), editable quantity, and Confirm. Low confidence opens with the count field empty. Acceptance: UI tests; edit diff stored; no default operation pre-selected.

**INV-17 — Safeguards (BUILD).** `tenant_flags` and a global flag: `ai_suggestions_enabled`, `monthly_model_budget_usd`, `max_photos_per_hour`. Anomaly checks: suggested change over X percent from last approved count, count outside min/max, repeated identical outputs. When off or over budget, the app falls back to manual mode with a clear banner. Acceptance: tests flip each flag and verify fallback.

**INV-18 — Offline (BUILD).** Photos and manual counts queue encrypted on the phone; suggestions are created only when online; offline confirmations are stored as `offlinePIN` drafts and need online review before becoming records (per `docs/manager-approval-auth-contract.md`). Acceptance: airplane-mode test on device; no silent overwrite on sync conflict.

**INV-19 — Hive event types (BUILD).** Add event schemas under `schemas/hive/events/` (proposed) for the types in section 6. Payload validators reject any field named or shaped like a quantity, price, or image. Acceptance: tests in `tests/` reject a payload carrying `quantity`.

**INV-20 — Eval set and model gate (BUILD).** 200+ labelled photos from staged shelves and, with consent, the pilot shop; report exact-match rate, within-5-percent rate, and identity accuracy by scene type (shelf, freezer, dense). CI job blocks a model or prompt change that drops a metric. Acceptance: eval report committed (no raw photos in Git; store them in the tenant-owned or test bucket).

**INV-21 — Website Ember model (BUILD).** `Ember/service/server.js` defaults to `gpt-4.1-mini`, which OpenAI lists as deprecated. Change the default to the model picked in INV-02; keep `store: false`. Acceptance: `ember-service.yml` CI passes; no key in repo.

**INV-22 — Notices (BUILD).** Additive update to `website/privacy.html` and a one-page employee notice draft under `docs/`. Acceptance: text matches INV-04 decisions; marked draft until counsel review.

**INV-30 — Ziegenfelder scope and security packet (DECIDE, Later).** One cold room, 90 days, $1,500/month, setup waived (`PRICING_3_TIER_SYSTEM.md`). Decide what we promise in writing about data location, retention, and subprocessors.

**INV-31 — Silo deployment (BUILD, Later).** Separate database project, bucket, and KMS key per Facility tenant, provisioned from the same migrations. Acceptance: scripted provisioning; isolation tests run against it.

**INV-32 — Two-person rule and lot fields (BUILD, Later).** Approver must differ from capturer; second approver above threshold. Add optional lot code, location, and date fields so records can support FSMA 204 key data elements if the customer's foods are on the Food Traceability List (compliance date July 20, 2028).

**INV-33 — Glasses still photos (BUILD, Later).** After PR #57 is merged, add DAT device session and photo capture on iPhone; feed the same INV-13 pipeline. Meta describes DAT as developer preview; do not assume public App Store distribution (PR #57 doc). Acceptance: physical-glasses test log.

**INV-34 — SOC 2-lite (BUILD, Later).** Access review, MFA on all vendor consoles, backup restore drill, incident runbook, vendor list with DPAs. Docs under `docs/security/` (proposed).

**INV-35 — Monthly statement and export (BUILD, Later).** Per tenant: approved records for the month with approver names and the audit head hash, as PDF and CSV.

## 6. Hive event schema sketch

Uses the existing envelope (`schemas/hive/message-envelope.schema.json`, `message_type: "event"`). Tenant comes from the envelope scope and the sender's registration; cross-tenant routing is already denied in `hive_gateway/gateway.py`.

```json
{
  "event_name": "inventory.count.recorded",
  "event_version": 1,
  "tenant_ref": "tnt_7f3a...",
  "location_ref": "loc_91c2...",
  "record_id": "mov_01J...",
  "suggestion_id": "sug_01J...",
  "method": "ai_assisted",
  "approver_ref": "usr_hash_4b1e...",
  "second_approver_required": false,
  "model_ref": "vision-primary@pinned-id",
  "prompt_version": "count-v3",
  "confidence_band": "high",
  "audit_head_hash": "sha256:...",
  "occurred_at": "2027-02-10T15:04:05Z"
}
```

Event names: `inventory.suggestion.created`, `inventory.suggestion.rejected`, `inventory.count.recorded`, `inventory.movement.reversed`, `audit.anchor`, `system.health`, `system.killswitch.changed`, `model.budget.threshold`.

Forbidden in any payload: quantities, deltas, prices, product names or SKUs, photos or frames, photo URLs, user names or emails, free text from staff.

## 7. If you're an AI picking a task

1. Read section 2 (NON-NEGOTIABLES), `AGENTS.md`, and the task's related files.
2. Check section 8. Pick a task with status `open` whose DECIDE dependencies are `decided`. Do not start a BUILD task while any DECIDE it depends on is open; you may draft a proposal doc instead.
3. Claim it: open a draft PR from `ai/<agent>/inv-XX-short-name` that changes this file's status row to `claimed (<agent>, date, PR #)`. Owner stays unassigned until James or Robbie assign it. If someone already claimed it, pick another.
4. Keep the PR to one task. State purpose, files changed, tests, sources, security/privacy impact (`AGENTS.md` section 9).
5. Synthetic data only. No secrets. No real photos in Git.
6. When done, set the row to `in review` in the same PR. Humans merge and set `done`.
7. If you find a conflict with an existing doc, do not resolve it. Add it to section 9 and ask James and Robbie.

## 8. Status table

| ID | Type | Status | Owner / PR | Updated |
|---|---|---|---|---|
| INV-01 | DECIDE | open | James / Robbie | 2026-12-07 |
| INV-02 | DECIDE | open | James / Robbie | 2026-12-07 |
| INV-03 | DECIDE | open | James / Robbie | 2026-12-07 |
| INV-04 | DECIDE | open | James / Robbie | 2026-12-07 |
| INV-05 | DECIDE | open | James / Robbie | 2026-12-07 |
| INV-10 | BUILD | open (blocked: INV-01, INV-03) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-11 | BUILD | open (blocked: INV-10) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-12 | BUILD | open (blocked: INV-01, INV-10) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-13 | BUILD | open (blocked: INV-04, INV-10) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-14 | BUILD | in review (PR #69 foundation; follow-up drafts `ai/inventory-flow/inv14-*`) | unassigned (humans assign; any AI may claim) | 2026-12-13 |
| INV-15 | BUILD | open (blocked: INV-02, INV-10) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-16 | BUILD | open (blocked: INV-12, INV-15) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-17 | BUILD | open (blocked: INV-10, INV-15) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-18 | BUILD | open (blocked: INV-12, INV-13) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-19 | BUILD | open (blocked: INV-11) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-20 | BUILD | open (blocked: INV-02, INV-04, INV-15) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-21 | BUILD | open (blocked: INV-02) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-22 | BUILD | open (blocked: INV-04) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-30 | DECIDE | open | James / Robbie | 2026-12-07 |
| INV-31 | BUILD | open (blocked: INV-30) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-32 | BUILD | open (blocked: INV-30) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-33 | BUILD | open (blocked: PR #57, INV-13) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-34 | BUILD | open (blocked: INV-10) | unassigned (humans assign; any AI may claim) | 2026-12-07 |
| INV-35 | BUILD | open (blocked: INV-11) | unassigned (humans assign; any AI may claim) | 2026-12-07 |

## 9. Conflicts and gaps with existing docs (for humans; nothing changed)

- `Ember/architecture/BOUNDARIES.md` Phase 4 says app integration is not authorized. Count Assist needs that scope opened (INV-02).
- `Ember/service/server.js` defaults to `gpt-4.1-mini`, listed as deprecated on OpenAI's pricing page (read December 7, 2026). `EMBER_WHERE_SHE_LIVES.md` and `PRICING_RECOMMENDATION.md` cost math uses that model.
- `InventoryApprovalPolicy` requires manager approval only above 10 units or 20 percent. This plan requires a named human confirmation for every AI-suggested count, plus manager approval above threshold (INV-03).
- `docs/manager-approval-auth-contract.md`: the manager ID is a local label; online identity is not built. Fine offline; not acceptable as the approver of record online.
- Inventory data is device-local JSON (`InventoryStore.swift`) with no sync; there is no tenant database yet.
- Hive staging uses SQLite on a Render disk and bearer tokens from environment JSON (`docs/hive_authenticated_transport_2026-12-05.md`); production needs Postgres, mTLS, and key rotation (already listed as open in `docs/hive_protocol_reconciliation_addendum_2026-12-05.md`).
- PR #57 is registration and discovery only; no device session or photo capture. The pilot must run on the phone camera.
- 2026-12-13: `RealInventoryDetector` still returns on an unknown live-frame barcode without OCR. That live path was left unchanged because face blur is not on main and draft PR #104 is gating live scanners. Still-photo identification does fall through to OCR. Draft PR #103 defines `TenantBoundCatalog`; the matching code copies that interface because the plan is not on main. Live `DataScannerViewController` and Play services barcode scanning stay in the apps. This work does not remove them and does not add a flag that turns them on.


## Decision addendum — December 9, 2026 (D-INV-03)

The initial inventory approval policy in `docs/decisions/2026-12-09-inventory-approval-policy.md` is approved. This resolves the policy question in INV-03: any authenticated staff member may submit routine changes; every AI-generated count requires named human confirmation; manager approval is required at **10 units OR 20% variance**; only managers/owners may reverse movements; and, when enabled, the two-person rule prevents a submitter from approving their own significant change.

This addendum preserves the December 7 plan and its original conflict notes. INV-03 is approved as a policy decision, but implementation is not thereby complete. Online identity, tenant hosting, server-side role enforcement, and offline reconciliation remain separate dependencies. Do not start work that depends on unresolved INV-01 or other DECIDE items. The current mobile local-PIN identity is not an organization-verified role.


## Platform architecture decision addendum — December 11, 2026 (D-INV-01A)

Supabase Auth + Supabase Postgres are approved for the Collective Vision inventory platform; Render remains the Hive gateway. See `docs/decisions/2026-12-11-inventory-platform-architecture.md` and Issue #70 (INV-12).

This resolves provider/architecture selection and project provisioning for INV-01; the project owner confirmed Supabase is fully set up on December 11, 2026 (dashboard reference in `docs/supabase_project.md`). The remaining work is to verify migration/schema deployment, supply public client configuration securely to both apps, configure tenant/role membership, and complete integration/security tests. Offline reconciliation remains open. The existing `inventory_service/` migrations and synthetic Postgres tests are the database foundation; they are not proof that the live project has those migrations applied. Do not mark INV-10 or INV-12 complete until live integration and security tests are verified.
