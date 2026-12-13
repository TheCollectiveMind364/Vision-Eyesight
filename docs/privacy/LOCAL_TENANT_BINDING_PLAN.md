# Local tenant binding plan — iOS and Android inventory

**Purpose:** Specify how Collective Vision binds every local inventory read and write to the business the signed-in person has selected, and give issue #68 a matching interface to call while that binding is still unimplemented.

**Status:** Proposed plan. This document does not implement the binding, does not call a live database, and does not change store behavior.

**Date reviewed:** 2026-12-13

**Reviewed tree:** `main` at `0a4ffc033a1f9c95886c071dc3d045bcf8c74fe4`.

**Related:**

- Issue #70 (closed): https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/70
- Issue #68 (open): https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/68
- Draft pull request #94 (`ai/chatgpt/live-count` at `8bfa3d7df9a1b7430930346bedfa0a112097bef4`): https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/94
- Draft pull request #97: https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/97
- `docs/contracts/product-identification-result-v1.md`
- `docs/decisions/2026-12-11-inventory-platform-architecture.md` (D-INV-01A)
- `docs/manager-approval-auth-contract.md`
- `inventory_service/migrations/0001_tenant_core.sql`
- `inventory_service/migrations/0002_count_drafts.sql`

## How to read this document

- **Verified** means the cited file on `main` at `0a4ffc0`, or the cited commit of draft pull request #94, shows that behavior. Commands used: reading the files, and `git grep` / `git show` of `8bfa3d7`.
- **Required** means the future binding implementation must do this. This pull request does not do it.
- **Assumption** and **open question** are labeled. They are not findings and they are not decisions.
- Line numbers are from `0a4ffc0` unless a section names commit `8bfa3d7`.

## 1. Verified state on main

Issue #70 asked for Supabase Auth sign-in, membership loaded from the database, an explicit business choice when a person belongs to more than one business, and inventory API calls bound to that business. The issue was closed on 2026-12-13. On `main` at `0a4ffc0` the apps load memberships and can remember a choice. They still read and write inventory as one device-global store.

| What | Where | Verified behavior |
|---|---|---|
| Membership read | `apps/collective-vision-ios/CollectiveVision/Auth/SupabaseAuth.swift` lines 170–171 | `GET /rest/v1/memberships` filtered to the signed-in user, `active=eq.true`, role checked against `staff`, `manager`, `owner`. |
| Same read on Android | `apps/collective-vision-android/app/src/main/java/com/collective/vision/auth/SupabaseAuth.kt` lines 79–80 | Same path shape. |
| Business choice | `ActiveBusinessResolution` in `SupabaseAuth.swift` lines 82–95 and `ActiveBusiness.kt` lines 17–23 | One active membership is selected. Several memberships stay unresolved until the person chooses. A saved id is used only while it is still an active membership. |
| Choice is not a store key | `AccountAccessView.swift` lines 206–210; `MainActivity.kt` lines 168 and 186 | iOS publishes `activeBusiness` on the environment. Android `onAuthenticated` only dismisses the sign-in screen. Inventory opens later through an intent with no tenant extra. `InventoryActivity` does not reference auth or membership. |
| iOS inventory file | `InventoryStore.swift` lines 35–36 | One file: Application Support `collective-inventory.json`. `InventoryScreen.swift` line 35 defaults to that initializer. |
| iOS vendor file | `VendorScheduleStore.swift` lines 8–9 | One file: Application Support `collective-vendor-deliveries.json`. |
| iOS approval PIN | `ManagerPINVault.swift` lines 8–9 | One Keychain account, `offline-manager`, service `com.collectivevision.manager-pin`. |
| Android inventory | `AndroidInventoryStore.kt` lines 217–218 | One SharedPreferences file, `collective_inventory`, key `inventory_state`. |
| Android vendor schedule | `VendorScheduleStore.kt` line 9 | One SharedPreferences file, `collective_vendor_deliveries`, key `vendor_deliveries_v1`. |
| Android approval PIN | `ManagerPinVault.kt` line 24 | One SharedPreferences file, `manager_pin_vault`. |
| Actor string | `InventoryScreen.swift` lines 197 and 292; `InventoryActivity.kt` lines 384 and 754 | New local movements and reversals record `local-device-user`. |
| Server write functions | `rg` of `apps/` for `confirm_change`, `decide_approval`, and `submit_count` | No call sites. The functions exist in `0001_tenant_core.sql` (lines 354–358 and 449–451) and `0002_count_drafts.sql` (line 104). Each one sets the actor with `auth.uid()` inside `inventory.require_member` (`0001_tenant_core.sql` lines 285–298). The client cannot pass an actor parameter. |
| Count draft on device | `CountSessionViewModel.swift` | In memory for the current count. No count-draft file. |
| Barcode and OCR match tables | `RealInventoryDetector.swift` lines 75–108; `InventoryActivity.kt` lines 485–490 | Matching scans the product array it was given. There is no separate on-disk barcode index or OCR match table on `main`. |
| Shared recognition list | `CollectiveVisionApp.swift` lines 29–34; `SmithsWoodsCrossSeed.swift` lines 10–15 | The live count matches the global file unioned with `SmithsWoodsCrossSeed.recognitionCatalog`. |
| Android empty-store seed | `InventoryActivity.kt` lines 75–79 | When the global snapshot has no products, the activity writes `SmithsWoodsCrossSeed.sampleProducts()` into that global snapshot. |
| Offline continue | `MainActivity.kt` line 169 | "Continue offline" dismisses sign-in and leaves inventory reachable. |

`docs/SUPABASE_AUTH_IMPLEMENTATION.md` still says the next step is to connect auth to the inventory screens. Later commits added the business chooser. The store paths above are the later code.

## 2. Single TenantContext on each platform

**Required.** Each platform has one type, `TenantContext`, and one resolver, `TenantContextSource.resolve`. Screens, stores, PIN vaults, and matchers take a `TenantContext` from that resolver. They do not read a tenant id from a text field, a deep link, or a folder name the device invented.

```swift
enum TenantRole: String, Equatable, Sendable {
    case staff, manager, owner
}

struct TenantContext: Equatable, Sendable {
    let userId: UUID
    let tenantId: UUID
    let role: TenantRole
}

enum TenantContextSource {
    static func resolve(
        session: SupabaseSession?,
        memberships: [TenantMembership]?,
        savedTenantId: UUID?
    ) -> TenantContext?
}
```

```kotlin
enum class TenantRole { STAFF, MANAGER, OWNER }

data class TenantContext(
    val userId: String,
    val tenantId: String,
    val role: TenantRole,
)

object TenantContextSource {
    fun resolve(
        session: SupabaseSession?,
        memberships: List<TenantMembership>?,
        savedTenantId: String?,
    ): TenantContext?
}
```

`userId` is `session.user.id` (iOS) or `session.user.id` (Android). That is the same subject `inventory.current_user_id()` returns as `auth.uid()` when this session's access token is presented. `role` is the role on the membership row for `tenantId`, mapped only from `staff`, `manager`, or `owner`.

`resolve` returns a context only when all of the following are true:

1. `session` is non-nil.
2. `memberships` is non-nil. `nil` means the membership request failed or has not completed. An empty list means the request succeeded and returned no active rows.
3. Every row is active and the role is one of the three above. Both clients already reject any other role: iOS `memberships(for:)` at `SupabaseAuth.swift` lines 183–185, and Android `memberships` at `SupabaseAuth.kt` line 92. The resolver repeats that check so a hand-built list cannot widen it.
4. `ActiveBusinessResolution.resolve` is the selected case for this `savedTenantId`.
5. The selected row's user is the session user. The membership request is already filtered with `user_id=eq.<session user>`. The resolver still drops a row whose tenant id does not parse as a UUID.

`resolve` returns nil when the session is missing, the membership request failed, the list is empty, the person must still choose among several businesses, or the saved id is no longer an active membership. A single active membership may be selected by the existing `ActiveBusinessResolution` rule. Several memberships stay unresolved until the person taps one. The saved id in `ActiveBusinessStore` is a memory of that tap. It is not membership.

**Required.** Call `resolve` again after every successful membership fetch, including session restore. A fetch failure clears the in-memory context. The saved id may remain on disk so the same person can be offered that business again after a later successful fetch. The saved id must not open a store during the failure.

**Required.** `userId`, `tenantId`, and `role` are `let` / `val`. Replacing the business constructs a new context and discards the old in-memory stores. Section 5 describes that handoff.

Android `tenantId` and `userId` are lowercase UUID strings. iOS stores `UUID` values and formats the directory key with lowercase `uuidString`. Both platforms use the same key string.

## 3. Local reads and writes are keyed by tenant id

**Required.** Business data for a tenant lives under one directory key and nowhere else:

```text
Shops/business-<lowercase-uuid>/
```

`<lowercase-uuid>` is the canonical 8-4-4-4-12 hex form, lowercase, with hyphens. Any other string is refused before a path is joined. The implementation rejects path separators, `..`, and a second `Shops` segment.

| Record | Relative path inside the tenant directory | On `main` today |
|---|---|---|
| Inventory snapshot (products, movements, pending approvals, approval history, approval policy) | `collective-inventory.json` | Application Support root on iOS. SharedPreferences `collective_inventory` / `inventory_state` on Android. |
| Vendor schedules | `collective-vendor-deliveries.json` | Application Support root on iOS. SharedPreferences `collective_vendor_deliveries` / `vendor_deliveries_v1` on Android. |
| Count draft | `count-draft.json` | Not stored. `CountSessionViewModel` is in memory only. The server table `inventory.count_sessions` already has `tenant_id`. |
| Barcode match table, when issue #68 adds one | `barcode-index.json` | Not stored. Matching scans the product array. |
| OCR match table, when issue #68 adds one | `ocr-match-table.json` | Not stored. |
| Product reference files, when draft pull request #94's tree is present on a device | `ProductReferences/<product-uuid>/` (`vision-v2.bin`, `product.txt`) | Not created by `main`. Created under the scope directory at `8bfa3d7`. |

iOS root for that relative path is Application Support. Android root is `context.filesDir`. Android business data moves to those files. It does not stay as extra keys inside `collective_inventory`, because that file is the legacy global snapshot and one preferences XML can be opened as a whole.

**Required.** Approval PIN verifiers are keyed by the same tenant id. They are not business catalogs, and they still follow `docs/manager-approval-auth-contract.md`: a PIN proves the device verifier, and the server role comes from the membership row.

| PIN | iOS Keychain account (service unchanged: `com.collectivevision.manager-pin`) | Android preferences name |
|---|---|---|
| Manager approval verifier | `manager-business-<lowercase-uuid>` | `manager_pin_vault_business_<lowercase-uuid>` |
| Shop-entry verifier, when the #94 unlock exists | `shop-entry-business-<lowercase-uuid>` | `shop_entry_pin_business_<lowercase-uuid>` |

The two accounts stay distinct. Enrolling one must not copy the verifier into the other.

**Required.** Session tokens stay one per signed-in user (`SupabaseSessionVault`, Android `supabase_session_v1`). They are identity, not a tenant catalog. `ActiveBusinessStore` (`activeBusiness.<user>` on iOS, `collective_active_business` on Android) stays a per-user memory of the chosen tenant id. Opening a catalog uses `TenantContext`, then the directory key, and does not treat the saved preference as permission to read.

**Required.** There is no default tenant, no shared business directory, and no production read of the legacy global file once a context exists. The legacy paths remain on disk for the copy in section 6 and for recovery. `InventoryStore()` and `AndroidInventoryStore(context)` stay available to tests that pass an explicit file or a temporary preferences name. Production inventory, vendor, count, match, and PIN call sites take a `TenantContext`.

**Required.** An empty tenant directory may be created only after `resolve` has returned that context, and only to hold an empty snapshot the person is about to edit. The empty-save branch in `InventoryScreen.init` (lines 45–46) runs against that tenant file. It must not create or rewrite Application Support `collective-inventory.json`. A file that exists and cannot be decoded throws, and the caller must not replace it with an empty snapshot. Android must not call `SmithsWoodsCrossSeed.sampleProducts()` when a tenant snapshot is empty.

**Required.** `SmithsWoodsCrossSeed` remains in the repository. Business matching does not union `recognitionProducts(saved:)` or `sampleProducts()` into a tenant catalog. Tests that pass the seed array into a detector directly may keep doing so. That path is a fixture, not `TenantBoundCatalog`.

Hive node credentials (`InventorySyncCredentialStore`, Hive Keychain items) are device credentials for the gateway. This plan does not retarget them. They are not the inventory snapshot.

## 4. Fail closed, and switching businesses

**Required.** When `TenantContextSource.resolve` returns nil, business reads and writes do not run:

- Inventory load returns no products to the UI and does not open the legacy file.
- Inventory save, vendor save, count-draft save, barcode-index save, and OCR-table save throw before creating a file.
- PIN enroll and PIN verify for a business tenant do not run.
- `matchBarcode` and `matchLabelLines` return the refused result in section 8 and open no directory.
- `confirm_change`, `decide_approval`, `submit_count`, and `reverse_movement` are not called.
- The in-memory count session is cleared.

"Continue offline" and a failed membership refresh are nil contexts. The inventory screen can explain that a verified business is required. It shows no other business's products while it does.

**Required.** Switching from tenant A to tenant B:

1. Drop in-memory products, movements, approvals, vendor rows, count-session items, and match results that were loaded for A.
2. Release the A store. The next read uses a store opened with B's context.
3. Load B's directory only.
4. The product-provider closure passed to `RealInventoryDetector` is replaced in the same step. It must not keep A's array.

After the switch, a lookup for a barcode that exists only under A returns no product. Opening A again returns A's product. B's writes are absent from A's snapshot. The UI must not merge the two arrays, and it must not keep showing A's names while B's file loads.

A saved choice that fails the next membership check clears the in-memory context and follows the nil rules above. `ActiveBusinessResolution` already returns `needsChoice` or `none` in that situation. The binding treats both as nil context.

## 5. Actor attribution

**Verified.** `inventory.confirm_change` sets the confirming person to the UUID returned by `inventory.require_member`, which is `auth.uid()` (`0001_tenant_core.sql` lines 361 and 441). `decide_approval` and `submit_count` do the same for the deciding or submitting person. `inventory.write_audit` stores `auth.uid()` as `actor_id` (line 282). None of these functions takes an actor argument.

**Required.** New local movement rows, pending-approval `submittedBy`, and reversal rows store the session user's UUID string (lowercase) in `actorID` / `actorId` / `submittedBy`. The literal `local-device-user` is not written for new business rows. Rows already inside a legacy file keep the actor string they have, because section 6 copies bytes and does not rewrite them.

**Required.** The RPC body omits any actor field. The access token is the session access token. If the local draft's actor string is present and is not the current session user's UUID, the client does not send the RPC. The server would attribute the row to whoever the token is; sending it would record the wrong person. Offline PIN decisions stay marked `offlinePIN` and are not sent to `decide_approval`. That matches the existing approval contract. Whether an offline PIN decision may later be reconciled is still the open item in D-INV-01A. Until a human decides that, the client leaves the offline PIN decision on the device.

## 6. Migration of the existing global file

**Required.** The legacy bytes stay in place. The implementation copies them into the one tenant a person explicitly assigns, checks the copy, and leaves the source unchanged.

Legacy sources on a device that has run `main`:

- iOS: Application Support `collective-inventory.json` and `collective-vendor-deliveries.json`.
- Android: the string stored at `collective_inventory` / `inventory_state`, and the string stored at `collective_vendor_deliveries` / `vendor_deliveries_v1`.
- PIN verifiers: iOS Keychain account `offline-manager`, Android preferences `manager_pin_vault`.
- iOS `ProductReferences/` at the Application Support root, only when a build that contains draft pull request #94 has already created it.

**Required.** The copy runs only after `resolve` has returned a context and the signed-in person confirms that this device's existing file belongs to that one tenant. A single membership is not enough on its own: Android may already have written the Smith's seed into the global snapshot (`InventoryActivity.kt` lines 75–79), and iOS matching may have been showing that seed beside saved products. The confirmation names the tenant and the product count in the file. Declining the confirmation copies nothing.

The copy is not repeated into a second tenant. A person who belongs to two businesses picks one assignment. The other business starts from that business's own directory.

Steps:

1. If the source is missing, write nothing and record nothing.
2. If `Shops/business-<uuid>/legacy-copy-record.json` already exists and the hashes in it still match the source, leave every inventory byte as it is.
3. Copy the source to the destination path. If the destination file already exists, compare hashes. When they differ, write the new copy under `Shops/business-<uuid>-retry-<ISO-8601 time>/` and leave both earlier copies untouched. Do not write a success record.
4. Compare SHA-256 and byte length of the destination to the source. For Android preferences, the source bytes are the UTF-8 JSON string of `inventory_state` or `vendor_deliveries_v1`, copied into the destination JSON file.
5. When every source that was present matches its destination, write `legacy-copy-record.json` in that destination directory. Fields: source location, destination path, SHA-256, byte length, ISO-8601 time, session user id, tenant id. The record is its own file. It is not inserted into `collective-inventory.json`.
6. PIN verifier bytes are copied into the tenant account from section 3 and read back for an equality check. The original account stays enrolled.
7. After the success record exists, business reads and writes use the destination the record names. The legacy locations are not opened for new writes.

A hash mismatch with no success record leaves the app in the nil-context behavior for that catalog: the person sees an error that a human must resolve, and the original bytes stay. Re-running after a success record must not modify inventory bytes.

**Required.** This procedure does not delete, truncate, or rewrite the legacy file, the legacy preferences value, or the legacy Keychain item. It does not copy `Shops/` into itself. It does not read `Shops/practice/` as a source. Practice data from draft pull request #94 is covered in section 7.

## 7. Alignment with draft pull request #94 ShopScope

**Verified** at `8bfa3d7`, `apps/collective-vision-ios/CollectiveVision/Inventory/ShopStorage.swift`:

```swift
enum ShopScope: Hashable {
    case practice
    case local(UUID)
    case business(UUID)

    var key: String {
        switch self {
        case .practice: return "practice"
        case .local(let id): return "local-" + id.uuidString
        case .business(let id): return "business-" + id.uuidString
        }
    }
    var managerAccount: String { self == .practice ? "offline-manager" : "manager-" + key }
    var accessAccount: String { "shop-entry-" + key }
}
```

`practice` uses the Application Support root, which is the legacy global file. `local` and `business` use `Shops/<key>/`. `ShopIsolationTests` shows two directories on one phone do not read each other's files. The pull request body says there is no server isolation claim. Draft pull request #97, section 6, requires the client to refuse `ShopScope.business` when no server membership result exists, and to keep Practice and local PIN shops labeled as on-this-phone prototype scopes.

**Required** alignment, without editing `ai/chatgpt/live-count`:

- `ShopScope.business(tenantId)` is the directory for a `TenantContext` whose `tenantId` is that UUID. The folder is opened only after `TenantContextSource.resolve` returns that context.
- The directory key in this plan is `business-` plus the lowercase UUID. `ShopScope.key` at `8bfa3d7` appends `UUID.uuidString`, which is uppercase on Apple. Those two strings would be two folders for one tenant. The binding implementation lowercases the UUID before building `business-<uuid>`, `manager-business-<uuid>`, and `shop-entry-business-<uuid>`. When #94 is updated, `ShopScope.business` should use that same lowercase key so the folders meet. This plan does not change #94's branch.
- `ShopScope.practice` and `ShopScope.local` are prototype scopes from that draft. They are not `TenantContext` values. Business reads, business writes, and issue #68 matching do not open them. Customer inventory does not fall back to Practice when the membership check fails. That is the same fail-closed rule #97 states for a missing membership result.
- #97's copy of the legacy root into `Shops/practice/` preserves a prototype copy. This plan's copy into `Shops/business-<uuid>/` is a separate assignment, confirmed by the person, from the legacy root. Neither copy deletes the root. If both drafts land, a device may hold the root, a Practice copy, and one business copy. Later writes under Practice stay in Practice unless a human later assigns them. This plan does not perform that second assignment.
- #97's file-protection requirements (complete protection, backup exclusion, crop-only fingerprints) still apply to files this binding creates on iOS. This plan does not repeat that specification and does not weaken it. Android file copies should use the app's private files directory, which other apps cannot read. This plan does not add a new encryption scheme beyond the existing PIN vault.

## 8. Interface for issue #68

Issue #68 requires business context for catalog matching and forbids cross-business product lookup. Its result shape is `docs/contracts/product-identification-result-v1.md`. The matching code being written now should call the two functions below and should not call `InventoryStore().load()`, `AndroidInventoryStore(context).load()`, or `SmithsWoodsCrossSeed.recognitionProducts` for a business identification.

```swift
struct BarcodeCatalogMatch: Equatable, Sendable {
    var productId: UUID?
    var refused: Bool
}

struct LabelCatalogCandidate: Equatable, Sendable {
    var productId: UUID
    var score: Double
}

struct LabelCatalogMatch: Equatable, Sendable {
    var candidates: [LabelCatalogCandidate]
    var refused: Bool
}

protocol TenantBoundCatalog: Sendable {
    func matchBarcode(
        rawValue: String,
        tenantId: UUID,
        context: TenantContext?
    ) -> BarcodeCatalogMatch

    func matchLabelLines(
        lines: [String],
        tenantId: UUID,
        context: TenantContext?
    ) -> LabelCatalogMatch
}
```

```kotlin
data class BarcodeCatalogMatch(val productId: String?, val refused: Boolean)

data class LabelCatalogCandidate(val productId: String, val score: Double)

data class LabelCatalogMatch(val candidates: List<LabelCatalogCandidate>, val refused: Boolean)

interface TenantBoundCatalog {
    fun matchBarcode(rawValue: String, tenantId: String, context: TenantContext?): BarcodeCatalogMatch
    fun matchLabelLines(lines: List<String>, tenantId: String, context: TenantContext?): LabelCatalogMatch
}
```

**Required** behavior of both functions:

1. If `context` is nil, or `context.tenantId` is not `tenantId`, return `refused = true`, `productId = null`, and `candidates` empty. Open no directory, including the legacy global file and any other tenant directory.
2. If `context.tenantId` equals `tenantId`, read products only from `Shops/business-<lowercase-uuid>/collective-inventory.json` (Android: the same relative path under `filesDir`). A barcode or label that exists only in another tenant's file yields `productId = null` or an empty candidate list, with `refused = false`.
3. Barcode matching uses that snapshot's barcode and SKU, trimmed. At most one product id is returned. Zero matches return `productId = null` and `refused = false`.
4. Label matching uses only that snapshot. `candidates` are ordered by `score` descending. `score` is evidence for a person to review. An empty line list returns an empty candidate list and `refused = false`.
5. Neither function writes a file, inserts a product, or changes a quantity.
6. Neither function unions `SmithsWoodsCrossSeed` into the snapshot.

How #68 fills `docs/contracts/product-identification-result-v1.md` from these results:

| Match result | Identification result |
|---|---|
| `refused == true` | `status = unavailable`, `candidateProductIds` empty, `requiresHumanSelection = true`. Manual search and manual count stay available. |
| Barcode `productId` set | `method = barcode`, `status = matched`, `requiresHumanSelection = false`, `candidateProductIds = [productId]`. OCR does not replace this id. |
| Barcode `productId` null and `refused == false` | Continue to on-device OCR. `matchLabelLines` supplies `candidateProductIds` in score order. `method = ocr` when candidates exist, otherwise `unmatched`. `requiresHumanSelection = true`. `status = ambiguous` when candidates exist, otherwise `unmatched`. |
| OCR candidates | Never `status = matched` and never `requiresHumanSelection = false`. |

The `tenantId` argument is the id the caller claims to be matching. The `context` argument is the verified context. Both are required so a caller that still holds yesterday's tenant id cannot read that directory after the context has changed. Issue #68's detector should take `() -> TenantContext?` (or the Android equivalent) and pass that value as both `tenantId` and `context` when the context is non-nil. When the closure returns nil, it calls the match functions with a nil context and does not read a catalog.

`RealInventoryDetector`'s current `productsProvider: () -> [InventoryProduct]` can remain for unit tests that inject a fixture array. The production closure in `CollectiveVisionApp.swift` lines 31–34 is replaced by the match functions above. Android `InventoryActivity.startBarcodeScan` (line 485) looks up `state.products` on the global snapshot. That lookup becomes `matchBarcode` for the active context.

## 9. When writes move to the server functions

**Verified.** D-INV-01A says the device-local store is an offline cache or draft and must not silently overwrite server stock. Issue #70 says the same. The live project still needs a human to confirm that `0001_tenant_core.sql` and `0002_count_drafts.sql` are applied. This plan does not perform that check and does not ship a service-role key.

**Required** phasing:

**Phase A — local binding, still a draft.** Implement sections 2 through 8. Local files are tenant scoped. The UI labels them as a device draft. Stock shown from the local file is not described as the server's on-hand quantity. No RPC yet.

**Phase B — authoritative writes, after the human confirms the live migrations.** Each stock-changing confirm from a non-nil `TenantContext` calls the existing function with the user's access token and `Content-Profile: inventory`. `p_tenant` is `context.tenantId`. The client does not send a tenant id that failed `resolve`.

| Person's action | Function | Arguments the client sends |
|---|---|---|
| Confirm a stock change | `POST /rest/v1/rpc/confirm_change` | `p_tenant`, `p_product`, `p_operation` (`set_on_hand`, `receive`, or `deduct`), `p_quantity`, `p_expected_on_hand`, `p_reason`, `p_idempotency_key`, `p_source`, `p_suggestion` |
| Manager approves or rejects | `POST /rest/v1/rpc/decide_approval` | `p_request`, `p_approve`, `p_reason` |
| Submit a count sheet | `POST /rest/v1/rpc/submit_count` | `p_session`, `p_edits`, `p_note` |
| Reverse a recorded movement | `POST /rest/v1/rpc/reverse_movement` | `p_movement`, `p_reason`, `p_idempotency_key` |

`p_operation` maps from the app's `setOnHand` / `SET_ON_HAND`, `receive` / `RECEIVE`, and `deduct` / `DEDUCT`. `p_source` uses the server enum (`manual`, `barcode`, `import`, `glasses`, `integration`, `ai_assisted`). `ai_assisted` requires `p_suggestion`, which the function already enforces.

The idempotency key is generated once per intended operation and stored on the local draft. A retry sends the same key. The local on-hand display updates from the JSON the function returns (`recorded` or `pending_approval`), not from the client's arithmetic, when the call succeeds. A rejection leaves the local draft unposted and shows the server message.

`decide_approval` loads the request and checks the manager or owner role for that request's tenant. The client sends a request id that was loaded for the active context. `submit_count` checks membership of the session's tenant. The client sends a session id whose `tenant_id` is the active context. `reverse_movement` is manager or owner only on the server. A local reversal recorded as `local-device-user` is not sent as if it were already authoritative.

**Phase B does not start** while `resolve` returns nil, while the live-migration confirmation is still open, or for `ShopScope.practice` and `ShopScope.local`. Offline, the client keeps the tenant-scoped draft and does not present it as posted. It does not upload a queue until the open offline-reconciliation decision in D-INV-01A is made. That is fail closed, and it leaves the draft on the device.

Server row-level security remains the boundary. A client that sends another tenant's id still depends on `require_member` to reject the call. The client-side context check is there so the app does not assemble that call.

## 10. Acceptance tests

The tests below are the binding's acceptance tests. This pull request adds them as skipped stubs only. The bodies stay empty so the stub does not pretend the binding exists. The implementation enables a test only after filling in the assertions below.

Shared fixture, both platforms, using temporary directories or temporary preferences names. No network.

**Cross-tenant read returns nothing.** Write a product with barcode `111` under tenant A. Open tenant B and call `matchBarcode("111", tenantId: B, context: B)`. The result is `productId = null`, `refused = false`. `matchLabelLines` for A's product name under B returns an empty candidate list. A's file still contains the product. A call with `tenantId: A` and `context: B` returns `refused = true` and does not return A's product.

**No-tenant state blocks writes.** `resolve` is nil. Save of an inventory snapshot, a vendor schedule, a count draft, and a barcode index throws. The legacy global file's bytes are unchanged. `matchBarcode` and `matchLabelLines` return `refused = true`. No `Shops/business-*` directory is created.

**Switching tenants isolates data.** Under A, save a product named `A-only`. Switch to B. B's product list has no `A-only`. Save `B-only` under B. Switch back to A. A's list has `A-only` and does not have `B-only`. The in-memory count session after the switch does not contain the previous tenant's items.

Additional checks the same suites should gain when the implementation is filled in, still skipped in this pull request:

- The legacy file's SHA-256 after a successful copy equals its SHA-256 before the copy.
- A new movement's actor is the session user's UUID, and the value `local-device-user` is absent from rows written after the copy.
- An empty tenant snapshot does not gain `SmithsWoodsCrossSeed` products.
- `matchBarcode` does not return a product that exists only in the shared recognition catalog.

iOS stubs: `apps/collective-vision-ios/CollectiveVisionTests/LocalTenantBindingTests.swift`. Android stubs: `apps/collective-vision-android/app/src/test/java/com/collective/vision/auth/LocalTenantBindingTest.kt`.

## 11. What this pull request leaves untouched

- No change to `InventoryStore`, `AndroidInventoryStore`, auth screens, or the server functions.
- No edit to draft pull request #94's branch or to draft pull request #97.
- No comment, reopen, or close on issue #68, issue #70, or those pull requests.
- No live Supabase call, migration apply, or deployment.
- No deletion of the Smith's seed sources. Section 3 stops future business matching from treating them as a tenant catalog. Removing the seed files would be a separate proposal.

## 12. Open questions

1. Who confirms, on a given device, that the existing global file belongs to a named tenant? The copy in section 6 waits for that confirmation. **Open. Human decision.**
2. Offline reconciliation of drafts and `offlinePIN` decisions remains open in D-INV-01A. This plan keeps those drafts on the device and unsent. **Open. Human decision.**
3. Whether a later human assignment may copy Practice-scope writes from #94 into a business tenant. This plan does not. **Open. Human decision.**
4. Whether `ShopScope.key` on the #94 branch will lowercase the UUID. This plan uses lowercase so the folder matches the UUID text PostgREST already returns. **Coordination with the author of #94. This pull request does not edit that branch.**
5. Live confirmation that the inventory migrations are applied stays the gate for phase B. **Open. Human verification. This plan does not perform it.**
