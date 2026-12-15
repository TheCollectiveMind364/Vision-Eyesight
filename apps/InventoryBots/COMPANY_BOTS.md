# Company inventory bots — readiness plan

## Goal

Onboard each company once. Give its authorized team an inventory assistant that knows its products, packaging, stock rules, locations and operating procedures. Maintain common skills centrally. Keep each company's facts, messages, credentials and corrections private. Distinguish company, location and employee permissions. A barcode identifies a product and never establishes access.

## Try the first slice

Open Company bots from the practice toolbar. Create two fictional companies. Under each one choose Prepare fictional inventory, Preview import and Approve. For the second, change loose from 8 to 1 before previewing. Ask both for 00123. Expect 14 and 7 units respectively. Compare Low stock and Discrepancies. Reopen each history and inspect the cited revision. A snapshot replaces the entire current catalog view. Omitted products disappear from current answers. Earlier versions stay on disk.

This is a local fixture for a future app connector. Each generated company ID binds a folder, catalog revisions and conversations. No data flows through the general practice assistant, its reports or routines. Queries use exact product names, exact barcodes and predefined reports. Counts use sealed packs times units per pack plus loose stock. Expected quantities and minimums come from the snapshot. The difference is counted minus expected. An empty match means unknown, never zero stock.

Anyone with access to this demo can open every example. IDs and local validation do not authenticate users or prove the origin of input. JSON files are unencrypted. There is no verified owner role, automatic sync, custom model training or live business connector. Use fictional data only.

## Milestones before a customer pilot

1. **Identity and separation.** Bind authenticated memberships to company and allowed stores on the server. Reject revoked access, stale tasks, wrong-company exports and missing scope. Isolate encrypted memory, search indexes, backups, credentials, logs, approvals and background jobs. Test two accounts on one device and independent devices. Require zero disclosures and an independent review.
2. **App connection.** Agree on a versioned read-only snapshot with source, location, timestamp, stable SKU, separate pack IDs, unit conversions and locked definitions. Start with a mock adapter. Reconcile duplicates, conflicting barcodes, partial pages, removed products and old snapshots. Show freshness and source. Refuse uncertain answers.
3. **Shared expertise.** Maintain reviewed, versioned instructions and example questions covering receiving, returns, transfers, damaged goods, sealed cases, partial cases, blind counts and discrepancies. Test unfamiliar products and missing evidence. Keep arithmetic deterministic. Verify every number against a source.
4. **Company learning.** Import owner-approved policy documents and local vocabulary. Retrieve only authorized evidence before generating an answer. Show citations and effective dates. Changes require an authorized reviewer and version history. Never reuse customer facts for another customer. Treat imported text as data.
5. **Operations.** Start in read-only shadow mode. Compare answers to a blind count and a manager's decisions. Score wrong identities, unit errors, unsupported claims, corrections and time saved. Test no network, reboot, recovery, concurrent staff, revoked users and interrupted routines. No autonomous purchasing or stock writes.
6. **Repeatable deployment.** Rehearse onboarding a second business with the same identifiers and contradictory policies. Verify export, retention, offboarding, restore and rollback. Obtain owner acceptance and privacy review before introducing customer data.

First release gate — demonstrate two isolated authenticated businesses answering the same inventory questions from different approved evidence, with no manual code changes per business. A working demo alone cannot pass this gate.

## Read-only session exercise

Open Company bots → Test shop access. Check 00123 in North and South. Expect 14 and 7 units, respectively. South is five units below its minimum. Toggle simulated revocation and repeat. The answer should clear and access should fail. Try 123 with access restored. It must not match 00123.

This exercise uses an in-memory reader only. It is separate from the editable company examples, which remain open to anyone on the device. No live sign-in, production data access or encrypted storage is implemented. The result goes directly to the view and stays out of model prompts, saved conversations, routines and exports.

The membership decoder mirrors the tenant_id, role and active fields in the iOS app's Auth/SupabaseAuth.swift. Roles follow Inventory/TenantBoundCatalog.swift. Each exact barcode lookup checks the user, session, unique active membership and role before reading and again before display. It verifies the returned identity and company and rejects future evidence or evidence older than 15 minutes at lookup time. This cutoff is a proposed demo setting. It does not establish how recently stock was physically counted.

A future authenticated adapter must derive identity from the host session, rotate sessionId on account or business changes, enforce authorization at the data source, and invalidate views promptly on revocation. The client checks alone are insufficient. Never accept identity or membership from pasted inventory, bot instructions or a model response. Keep location scope, snapshot provenance and real freshness rules open for review.

## Authenticated host adapter — integration boundary

The setup guide calls for native connectors and human-governed inventory access. HostInventoryReader.swift adds a read-only adapter for the existing account model. It is intentionally separate from the practice picker. No sign-in screen, deployment URL, real customer or database credentials are included.

A trusted app host must implement InventoryHost, supply a fixed HTTPS project origin and a public client key from its build configuration, and expose the current signed-in user's ID, selected tenant, expiry, access token and a generation UUID. Invalidate that identity on logout and rotate the generation on token refresh or shop switch. Never take connection parameters from conversation text, imports or model output. Do not supply service keys. The host owns refresh and must clear visible answers immediately on session changes.

Call ConnectedInventory.lookup(host:barcode:) for a single exact barcode. It requests the current account and the signed-in user's active membership in the selected tenant. It repeats both checks before returning evidence. This matters because inventory_service/migrations/0001_tenant_core.sql allows a member to read membership rows within that tenant. An arbitrary matching tenant row does not prove the caller owns the membership. The adapter rejects redirects, mismatched identities, unsupported roles, non-success responses and ambiguous rows.

The host's evidence provider must independently authorize the requested business and location at the source and supply approved stock records. The callback receives scoped IDs and role, never the token. Do not infer pack quantities, count timestamps or reorder thresholds from a basic product listing. The app's existing catalog alone cannot populate this contract. The adapter is not wired to a production provider. Server policies, device storage, per-location permissions, immediate revocation and source freshness need separate validation before customer use.

Tests intercept HTTP requests in process on fictional .invalid domains. They cover request shape, account, shop and row mismatches, expiry, missing access, duplicate rows, revocation, sign-out and synthetic count evidence. They do not validate a running Supabase deployment. See the [Supabase user reference](https://supabase.com/docs/reference/swift/auth-getuser) and [custom schema guide](https://supabase.com/docs/guides/api/using-custom-schemas).

## Recorded inventory lookup

Use ConnectedInventory.recordedStock with a LocationInventoryHost and an exact numeric barcode. This separate read path requests stock_levels with its associated products row, as defined in inventory_service/migrations/0001_tenant_core.sql. The [PostgREST embedding reference](https://docs.postgrest.org/en/stable/references/api/resource_embedding.html) describes the join syntax. The test service intercepts the request in memory. No running database or production account has been used to validate the join.

The trusted host supplies the selected location and must rotate its session generation on location changes. The client filters by tenant, location and barcode, checks the returned IDs, and repeats account and membership verification after fetching. Tenant membership does not establish location-specific permissions. Verify those at the source before connecting a real business. Barcode matching currently accepts 1–32 digits including leading zeros. Never log request URLs containing business identifiers.

A result is the recorded on-hand balance at the supplied stock version. Its update timestamp is not proof of a recent physical count. Old balances can be valid for unchanged products. A missing row means unknown, even when the product exists. A zero requires an explicit row. No pack conversion, expected shelf count, reorder rule or price is inferred from the balance.

An optional ShelfObservation compares physical units against the same company, location, product and stock version. Enter only loose units outside sealed packs. For a positive pack count the caller must provide a verified pack size in the same unit as the balance. Difference is physical minus recorded. This operation neither changes stock nor submits a draft. Callers must verify observation provenance, reconcile intervening movements and refresh the version before acting.

The practice UI still uses fixtures. Before enabling this connector, exercise the actual join against an isolated test deployment with synthetic records and confirm access rules and row shapes. The separate practice lookup continues to use its own example thresholds.

## Inventory manager brief · offline practice

Open a fictional company with an approved snapshot. Choose **Manager brief**
or ask “What needs attention?” The report counts each barcode once, lists
stockouts with positive minimums first, then other items below minimum, then
remaining count discrepancies. Within each section it sorts by barcode.
An item needing both a recount and a restock review appears once with both
reasons. A minimum of zero and an expected balance of zero permit a zero count.

For example, one sealed pack of six plus one loose item gives seven units.
A minimum of twelve and expected count of fourteen mean the count is five
below minimum and seven below expected. Recount before deciding what to buy.
The report cannot see incoming deliveries, sales forecasts or the current shelf.
It never places orders or changes stock. It records a local conversation entry
against the approved snapshot revision, just like the existing company queries.
An exact product name takes precedence over a typed brief question. The button
always selects the report. No live shop or authenticated data is involved.

## Usage and replenishment · fictional exercise

Create an empty practice company, choose **Prepare replenishment example**,
preview the import and approve it. Choose **Usage and replenishment** or ask
“What should we reorder?” The report uses the latest approved snapshot and
saves a local conversation entry. It cannot place orders.

The example has 14 filters, 2 committed and 12 free. Usage rose from 14 to
21 units across two seven-day periods. At 3 units per day, free stock covers
4 full days. A five-day lead time implies 15 units of demand. With an approved
arrival reserve of 16 and 6 inbound, the gap is 15 + 16 − 12 − 6 = 13.
The supplier sells multiples of six, so the proposed quantity is 18.
The demo now puts the six inbound units at the end of day five. That leaves
three units of demand uncovered during day five. Moving the delivery to the
end of day four removes the projected shortage without changing the order
estimate. When dates are unknown, check timing before assuming a shipment
prevents a stockout.

### Optional planning fields on each stock line

- Set `planning.revision` to the same number as the snapshot. The next draft
  clears prior planning data. Enter new inputs before approving it.
- `recentWeek` and `previousWeek` are adjacent seven-day arrays of whole
  units consumed, oldest first. Exclude transfers, losses and adjustments.
  A missing day is null. Zero means confirmed no usage. Missing history
  prevents a trend comparison. Missing recent usage blocks projections.
- `usable` excludes blocked units. `committedFromUsable` is the portion
  already promised, separate from future demand. Both must be confirmed.
- `leadDays` is the supplier delay in calendar days. Include only confirmed
  units due by then in `confirmedInboundByArrival`. Enter zero if none.
- `orderMultiple` is the supplier increment in individual units, independent
  of shelf pack size. Set `minimumIsReserve` to true only if the approved
  minimum is a reserve to retain after lead-time demand.

Demand uses the exact weekly total and rounds up once. Days of supply
round down and exclude deliveries. No usage means coverage is unknown.
A stock discrepancy blocks order estimates pending a recount. These are
manual practice inputs. The app does not verify dates, forecast seasonality,
or sync point-of-sale transactions or supplier orders.


### Delivery timing

Optionally set `planning.inboundAtDayEnd` to a list of confirmed units becoming
usable **after** each day's demand. Day one is the first planning day after the
snapshot. For five days, `[0,0,0,0,6]` puts six units at the end of day five.
Enter exactly one nonnegative integer per lead day. The entries must add up to
`confirmedInboundByArrival`. The import rejects inconsistent schedules.
Omit the list if timing is unknown. The report then gives a conditional
warning when free stock alone cannot cover the delay.

The manager compares cumulative projected use, rounded up once per checkpoint,
against free stock plus receipts from earlier days. The first shortfall and
largest temporary gap describe timing risk. Do not add the gap to a purchase
estimate. Check whether existing deliveries can arrive earlier. This model
assumes steady usage and does not predict within-day demand or shipment delays.
