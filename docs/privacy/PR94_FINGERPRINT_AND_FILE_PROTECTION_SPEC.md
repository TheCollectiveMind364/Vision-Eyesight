# PR #94 fix specification — object-crop fingerprints and local file protection

**Purpose:** Tell the author of draft pull request #94 what to change so a visual fingerprint is computed only from a validated crop of a face-blurred frame, local inventory files use iOS Data Protection, Practice legacy data is kept, and shop separation is not described as customer-ready.

**Status:** Proposed specification. Not implemented. This document does not change the draft branch.

**Date reviewed:** 2026-12-13

**Intended implementer:** the author of draft pull request #94, on that pull request's own branch.

**Reviewed commit:** `8bfa3d7df9a1b7430930346bedfa0a112097bef4` on `ai/chatgpt/live-count`.

**Pull request:** https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/94 (draft, open). Base branch of that pull request: `ai/issue-85-efficientdet-lite0-integration`.

**Sources:** the files at that commit cited below; pull request #94 body; `docs/IOS_INVENTORY_HANDOFF.md` at that commit; Apple Developer Documentation for `FileProtectionType.complete`, `FileProtectionType.completeUntilFirstUserAuthentication`, and `URLResourceKey.isExcludedFromBackupKey`.

**Related documents:** `AGENTS.md` (preservation, human confirmation before consequential writes, least privilege), `docs/PRESERVATION_AND_CHANGE_POLICY.md`, `docs/IOS_INVENTORY_HANDOFF.md` on the draft branch (historical; this spec does not replace it).

Line numbers below are from commit `8bfa3d7`. `ProductAppearance.swift` is not on `main`. Do not search `main` for these lines.

## How to read this document

- **Verified** means the cited file at `8bfa3d7` shows that behavior. Commands used: `git show` and `git grep` of that commit.
- **Required** means the implementation on the draft branch must do this before that draft is treated as privacy-reviewed.
- **Assumption** and **open question** are labeled. They are not findings.
- This spec does not claim a device test, a face detector accuracy rate, or that a feature-print vector can be turned back into a photograph.

## 1. Verified findings

### 1.1 A missing crop stores a feature print of the whole frame

`ProductAppearance.read` keeps the centered detector box when one exists. When none exists, it uses the entire source image:

```swift
let image = centered.flatMap { crop(original, $0) } ?? source
```

That image is the input to the feature print. The returned fingerprint is `VNGenerateImageFeaturePrintRequest` revision 2 data (`descriptor`, lines 96–104). Line 48 passes it through:

```swift
return ProductAppearance(title: title, unit: unit, notes: parts.joined(separator: " "), fingerprint: descriptor(image), options: options, guidance: guidance)
```

The centered filter (lines 25–27) checks `isValid` and that the box center is within 0.25 of the horizontal middle and 0.30 of the vertical middle. It does not check detector confidence, a minimum size, or a maximum size. For `framed == true` or `isBox == true`, line 19 sets detections to `[]`, so the object detector never runs and line 28 falls through to `source` unless rectangle detection later supplies a box (`isBox` only).

`ProductAppearance.draft` (lines 89–93) has a second full-frame path. A nil region, or a failed crop, calls `read(source, isBox: false, framed: true)`. Because `framed` is true, line 19 contributes no boxes, and line 28 again uses the whole frame. `RealInventoryDetector` calls this at line 109. When no single object surrounds the barcode, `region` is nil (line 105) and the single-label fallback still calls `draft(for:upright, region: nil)` (lines 108–109).

`InventoryStore.register` persists whatever `Data` it is given:

```swift
if let fingerprint { try fingerprint.write(to: file.appendingPathComponent("vision-v2.bin"), options: .atomic) }
try Data(text.utf8).write(to: file.appendingPathComponent("product.txt"), options: .atomic)
```

`ProductLearningSheet` passes `draft.fingerprint` into `inventory.register` on Confirm & lock. `InventoryScreenModel.addLook` (line 87) also stores `draft.fingerprint` inside the product definition, which `save` writes into `collective-inventory.json` (InventoryStore line 79). Both are persistence paths for the same vector.

The vector is a float buffer (`print.elementType == .float`), not a JPEG, PNG, or HEIC. Apple's feature-print API is not documented here as reversible. The verified privacy fact is narrower: if crop selection fails, the floats are computed from every pixel of the camera frame. A person standing in that frame contributes to the stored vector. The comment at lines 22–23 currently treats a detector miss as a reason to fingerprint the frame the worker is holding up.

`suggest` (lines 128–149) does not use `?? source`. It fingerprints a crop or it skips that box. It still fingerprints the unblurred frame, and its object boxes are filtered only by confidence `>= 0.5` (line 134) with no maximum size.

`colorSummary` (line 46) describes the same `image` the fingerprint uses. On a full-frame fallback, that sentence can be saved in `product.txt` and in the catalog notes.

### 1.2 Local files do not set a Data Protection class

Searched the iOS Swift sources at `8bfa3d7` for `FileProtection`, `NSFileProtection`, and `protectionKey`. No matches.

Writes use `.atomic` only:

| File | Location | What is stored |
|---|---|---|
| `collective-inventory.json` | `InventoryStore.save`, line 79 | Products, quantities, prices, movements, approvals, and look fingerprints |
| `vision-v2.bin` | `InventoryStore.register`, line 124 | Feature-print floats |
| `product.txt` | `InventoryStore.register`, line 125 | Name, barcode, SKU, notes |
| `collective-vendor-deliveries.json` | `VendorScheduleStore.save`, line 23 | Vendor delivery schedules |

`isExcludedFromBackup = true` is set only on the per-product reference folder (InventoryStore lines 114–115), before the files inside it are written. It is not set on `collective-inventory.json`, `collective-vendor-deliveries.json`, `vision-v2.bin`, or `product.txt`. Apple's `isExcludedFromBackupKey` documentation says to set the flag on the resource that must stay out of backups, and to set it again after a save because common file operations reset it to false. An atomic replace is such an operation. Setting the flag on the parent folder is not a substitute for setting it on each file.

`FileProtectionType.complete` means the file is encrypted and cannot be read or written while the device is locked or booting. `completeUntilFirstUserAuthentication` stays readable after the first unlock even if the device is locked again. That weaker class does not meet this spec. This review did not measure which class iOS assigns when the code sets none. The required change is to set `complete` explicitly.

The shop-entry PIN does not protect these files. `ManagerPINVault` stores the PIN verifier in the Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` (ManagerPINVault line 113). That is the verifier only. Inventory JSON and `vision-v2.bin` are ordinary files. A backup or an unlocked filesystem copy can be read without the PIN.

`InventoryScreenModel.init` (lines 45–46) writes a new catalog when `loadSnapshot()` returns nil, which today means the file is absent. A file that exists but cannot be read must keep throwing. Treating "locked by Data Protection" as "missing" would save an empty catalog over the shop.

### 1.3 Practice has no PIN and is the legacy directory

`ShopScope.practice.directory` returns the Application Support root (ShopStorage lines 21–23). Every other scope uses `Shops/<key>/`. The pre-scope inventory file is `collective-inventory.json` in that same root (`InventoryStore` default path on this commit's ancestor behavior, and `ShopIsolationTests.badShopFileNeverFallsBackToPractice`, which seeds Practice at the root and expects the name "Practice" to remain).

`LocalShopChooser` opens Practice with one button and no PIN (ShopWorkspace line 59). Local shops call `ManagerPINVault` for `shop-entry-<key>` (the unlock sheet). Practice never does. `ShopScope.practice.accessAccount` is `shop-entry-practice`, and `managerAccount` is `offline-manager`. Those strings exist. The Practice button does not use them. The chooser footer (line 61) states that Practice keeps earlier tests and that new shops have their own PIN.

Opening Practice therefore opens the legacy test catalog, including any `vision-v2.bin` already written under the root `ProductReferences` folder, with no shop-entry PIN.

### 1.4 Shop separation is device-local

`ShopScope.business(UUID)` is a folder name, `business-<uuid>`, under Application Support (ShopStorage lines 14 and 23). No membership request is made before a scope opens. The chooser creates `.local` shops and Practice only. The pull request body says "No server isolation claim." The handoff at this commit says to treat separation as device-local and that server authorization remains open. `ShopIsolationTests` shows that two directories on one phone do not read each other's files. That is a local filesystem test, not server-enforced membership.

## 2. Required fingerprint behavior

### 2.1 Validate the crop before any feature print

Add a pure checker, callable from tests without a camera or the EfficientDet model. Suggested name: `ObjectCropValidation`. All of the following are required for a crop to be valid. Failure of any one check makes the crop invalid.

| Check | Bound | Why this number |
|---|---|---|
| Face pass | The image the crop is taken from is the image a completed face pass returned. See section 2.3. | The crop and the feature print must share that image. |
| Geometry | `NormalizedBoundingBox.isValid` | Already defined: finite, inside the frame, positive area. |
| Object-detector confidence | `>= 0.50` | Same floor `suggest` already uses at ProductAppearance line 134. Enrollment must not be looser than counting. |
| Rectangle confidence | `>= 0.80` | Same floor as `VNDetectRectanglesRequest.minimumConfidence` at line 110. Do not use the image-classifier cutoff of 0.45 (line 34) as a crop check. |
| Center | `abs(centerX - 0.5) < 0.25` and `abs(centerY - 0.5) < 0.30` | The existing centered test (lines 26). |
| Minimum size | width `>= 0.12`, height `>= 0.12`, and width × height `>= 0.02` | Rejects specks and thin slivers. |
| Maximum size | width `<= 0.85`, height `<= 0.85`, and width × height `<= 0.50` | Rejects a box that is effectively the whole frame. |
| Pixels | The cropped bitmap is strictly smaller than the source in at least one dimension, and its pixel area is at most half the source pixel area. A nil `crop` result is invalid. | A crop that still equals the frame is the full frame. |

Constants live in one place so the tests and the call sites cannot drift. Do not raise `maximumArea` above 0.50 or `maximumSide` above 0.85 in this fix. A later change to those two caps needs a recorded human decision because it reopens the full-frame case.

Selection: among candidates that pass every check, use the largest area. If none pass, there is no fingerprint.

Box observations that only exist because they survived `minimumConfidence = 0.80` may be passed to the checker with confidence 0.80 when the rectangle API result used by the app does not expose a per-box score. Do not invent a higher score.

### 2.2 Refuse the full frame and ask for a re-aim

Remove the `?? source` fallback as a fingerprint input. `read`, `draft`, and `suggest` compute a feature print only from a crop that passed section 2.1. `draft(for:region: nil)` must not call `read` on the full frame.

When no candidate passes:

- `fingerprint` is nil.
- `descriptor` is not called.
- Guidance to the worker is: "Center one product and scan again. No visual fingerprint was saved."
- The automatic capture path does not call `register`, `addLook`, or any other inventory write.
- Color sentences and classifier tags for the saved notes come from a validated crop, or they are omitted. They must not describe the uncropped frame.
- On-device label text may still be offered for the worker to edit. This spec does not forbid that OCR. It does forbid saving a feature print, a color summary, or classifier tags taken from the uncropped frame. Whether uncropped OCR should also stop is an open question in section 6.

`ProductLearningSheet` shows that guidance and leaves the fingerprint nil. Confirm & lock may still save a name the worker submits with a nil fingerprint. That matches the existing optional-fingerprint behavior in `ProductRegistrationTests`. The saved record must not gain a `vision-v2.bin`, and the notes must not contain the dropped full-frame color sentence. The button path must not imply a visual record was stored. Use the same sentence: "No visual fingerprint was saved."

`suggest` keeps its current skip-when-crop-fails behavior and additionally rejects boxes that fail section 2.1, including the maximum size. Matching probes use the face-pass image from section 2.3.

Replace the comment at ProductAppearance lines 22–23. The replacement should say that a detector miss refuses the fingerprint and asks the worker to re-aim, and that label text is separate from the feature print. Do not leave a comment that tells the next editor to fingerprint the whole frame.

### 2.3 Feature prints come from a completed face pass

At `8bfa3d7`, no iOS Swift file blurs faces. `PhoneCameraAdapter` delivers the oriented camera image. `RealInventoryDetector` and `ProductAppearance` consume it directly.

Required order for every feature print, including `suggest` probes and enrollment:

1. Run an on-device Vision face-rectangle pass (`VNDetectFaceRectanglesRequest` or a successor that returns face rectangles on device) on the frame that would otherwise be fingerprinted.
2. If that request throws or returns an error, stop. Fingerprint is nil. Guidance is the re-aim sentence in section 2.2. Do not call `descriptor` on the raw frame.
3. If the request succeeds and finds no faces, continue with that frame. Zero faces is a completed pass, not a failure.
4. If the request finds faces, blur or pixelate each face on a bitmap copy before any crop. Expand each face rectangle by 20 percent of its width and height, clamped to the frame, so the obscured region covers the detected face rather than only an inner patch. This margin is a privacy parameter, not a measured detection rate.
5. Release the unblurred bitmap from memory before `descriptor` runs. Do not write either bitmap to disk.
6. Run object and rectangle detection, crop selection, and `descriptor` on the image from step 3 or 4 only. A crop rectangle taken from the raw frame is invalid even when the numbers in section 2.1 would otherwise pass.

The live preview in `ProfileCapture` may keep showing `vision.latestFrame`. That preview is not the fingerprint source and must not be written to a file.

Residual risk, unresolved: the back of a head, hands, reflections, and faces the detector misses can remain inside a valid product crop. A completed face pass with zero detected faces does not prove nobody is in the frame. The feature print is still a function of the crop's pixels. This spec does not claim those pixels are free of biometric information.

### 2.4 Do not retain raw images

Verified at `8bfa3d7`: `register` writes `vision-v2.bin` and `product.txt`. `recognizeLabel` in `InventoryScreen` (lines 718–746) loads a Photos picker image into memory for on-device OCR and does not write that image. No `jpegData` or `pngData` write exists under `CollectiveVision` at this commit.

Required:

- Do not add a JPEG, PNG, HEIC, or other image file to Application Support, the reference folder, temporary storage, or the shop directory for this flow.
- A reference folder may contain only `product.txt` and, when a validated fingerprint exists, `vision-v2.bin`.
- Do not pass Photos picker bytes to `descriptor` unless they have been through sections 2.1 and 2.3.
- Existing `vision-v2.bin` files stay on disk. Do not delete them as part of this fix. They may have been computed from a full frame. Replacing them requires a new enrollment that passes this spec, and a human decision before any bulk removal. Section 4 copies them. It does not empty them.

## 3. Required file protection

Add one helper, suggested name `LocalFileProtection`, and call it from every create and every write of shop data. Call it after the write returns, because an atomic replace can drop the backup-exclusion flag. Also set the directory's protection class before creating children, and still set each child file afterward so tests can read the attribute on the file.

For every path below, after create or write:

- `FileManager.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath:)`.
- `URLResourceValues.isExcludedFromBackup = true` on that URL.

Paths:

- `collective-inventory.json` for every scope, including the legacy root file.
- `collective-vendor-deliveries.json` for every scope, including the legacy root file.
- `ProductReferences/` and each product directory under it.
- `vision-v2.bin` and `product.txt`.
- `Shops/` and each `Shops/<key>/` directory.
- The migration record in section 4.

Apply the same helper when a later save rewrites an existing file.

`FileProtectionType.completeUntilFirstUserAuthentication` and `FileProtectionType.none` do not satisfy this requirement. The app already closes the open shop when the scene enters the background (`ShopWorkspace` lines 69–70). These files are read while the device is unlocked and a shop is open. A future feature that must read them while the device is locked needs an explicit human decision and must not downgrade the files in the meantime.

When `complete` makes a read fail because the device is locked, `loadSnapshot()` and `VendorScheduleStore.load()` throw. They must not return nil for a file that exists. `InventoryScreenModel.init` may create a catalog only when the file is absent.

The shop-name list in `@AppStorage("localShops.v1")` stays as it is. The chooser already shows shop names (footer, line 61). This spec does not move that list. Names on the chooser are not a substitute for protecting inventory, prices, schedules, and feature prints.

Leave the Keychain class for the shop-entry PIN at `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.

## 4. Practice scope and legacy data

Do not delete, truncate, or overwrite the legacy root files. That includes:

- `<Application Support>/collective-inventory.json`
- `<Application Support>/collective-vendor-deliveries.json`
- `<Application Support>/ProductReferences/` and everything under it

Do not copy the `Shops` directory into itself.

### 4.1 Copy, then switch reads

On launch, before Practice or any shop reads the catalog:

1. If a legacy file from the list above exists and no success record exists yet, copy that file or directory, preserving bytes. The first destination is `Shops/practice/`. Copy `ProductReferences` as a tree. Skip anything already under `Shops/`. If the destination already contains that file, do not overwrite it.
2. Check each copy against its source with SHA-256 and byte length. When the destination already exists and the hashes differ, leave both copies untouched and copy again into a new directory `Shops/practice-retry-<ISO-8601 time>/`. Do not write a success record until a destination matches. Until then, keep reading the root Practice catalog.
3. When every present legacy file has a matching copy in one destination, write `legacy-copy-record.json` in that destination. Include the source path, destination path, SHA-256, byte length, and the ISO-8601 time of the check. Do not put this record inside `collective-inventory.json`.
4. After that record exists, Practice reads and writes the destination the record names. The root files stay in place and are not opened for new writes.
5. If every candidate destination differs from the root and no success record exists, write nothing over any inventory file. Keep reading the root Practice catalog, surface an error that a human must resolve, and still apply section 3 attributes to the root files and to each copy.

Re-running migration after a success record must not modify inventory bytes. It may re-apply section 3 attributes.

Apply section 3 to the root files, to `Shops/practice/`, and to any `Shops/practice-retry-<time>/` copy.

`ShopIsolationTests.badShopFileNeverFallsBackToPractice` and `sameBarcodeIndependentCatalogsAndReferences` stay. Point their Practice setup at the directory Practice actually reads after this change, and keep the assertion that a damaged local-shop file does not load Practice's catalog. Add the byte-preservation test in section 5. Do not remove those test methods.

### 4.2 PIN gate without discarding data

Practice must not open the catalog until a shop-entry PIN is enrolled in `ManagerPINVault(account: ShopScope.practice.accessAccount)`, which is `shop-entry-practice`. Use the same rules as a new local shop: six or more digits, entered twice, stored only as the existing Keychain verifier.

If the worker does not enroll a PIN, the Practice button does not set the open flag. The files from section 4.1 remain on disk, protected, and unchanged.

This PIN is the shop-entry PIN. It is not the manager-approval vault (`offline-manager` or `manager-<key>`). Do not copy one verifier into the other.

The chooser footer may gain a sentence that Practice asks for a PIN before it opens and that earlier test files remain on this phone. Do not remove the existing sentence that new shops have their own PIN and that data stays on this phone.

The handoff's statement that Practice has no shop PIN is the behavior at `8bfa3d7`. Leave that handoff document as the record of that behavior. This spec is the change request. Do not silently rewrite the handoff.

## 5. Acceptance tests

Add these as Swift Testing tests next to the existing `CollectiveVisionTests` style (`@Test`, `#expect`). A new file such as `FingerprintAndFileProtectionTests.swift` is appropriate. Keep the tests free of network and of a live camera.

### 5.1 A frame with no valid crop produces no fingerprint and no write

Drive the pure checker and the enrollment function with a fixture that has no passing candidate (no boxes, or only boxes that fail section 2.1). Assert:

- The fingerprint result is nil.
- Guidance contains "No visual fingerprint was saved."
- The descriptor spy was not called.
- The automatic path did not create `vision-v2.bin`, `product.txt`, or `collective-inventory.json` in the temporary shop directory.

Include one case each for: no boxes, confidence 0.49, area above 0.50, area below 0.02, `sourceIsFaceBlurred == false`, and a crop whose pixel size equals the source. Each one yields nil and no file.

Also assert the positive case used by the checker: one centered box with confidence 0.50, width 0.40, height 0.40, on a face-pass image, is valid. This pins the bounds. It does not need a real feature print.

### 5.2 Files are created with the protection attribute

After `InventoryStore.save`, `InventoryStore.register` with a non-nil fingerprint, and `VendorScheduleStore.save` in a temporary directory, read `URLResourceValues` for `collective-inventory.json`, `collective-vendor-deliveries.json`, `vision-v2.bin`, and `product.txt`.

Assert for each file:

- `fileProtection == .complete`
- `isExcludedFromBackup == true`

This is the acceptance test on iOS, where Data Protection stores that attribute. Run it on an iOS simulator or device and record the result in the implementation pull request.

On a Mac test host that does not store `fileProtection`, do not treat a nil attribute as a pass. Leave the iOS test enabled for iOS and add the skipped stub in section 5.4 so the Mac suite lists the gap instead of failing closed on a platform that cannot represent the attribute. Backup exclusion is still asserted wherever `isExcludedFromBackup` reads back.

Add one assertion that `loadSnapshot()` throws when the file exists and the read fails, using a test double or a directory that is not a file. The existing unreadable-path coverage may be extended. The behavior under test is: a present file that cannot be read does not become an empty successful load.

### 5.3 Legacy Practice copy leaves the original bytes

In a temporary root:

1. Write a known `collective-inventory.json` and a known `ProductReferences/<id>/vision-v2.bin`.
2. Run the migration function.
3. Assert the root file's bytes and the root `vision-v2.bin` bytes are unchanged and both paths still exist.
4. Assert `Shops/practice/` contains matching bytes and a `legacy-copy-record.json` whose SHA-256 matches.
5. Run the migration function again. Assert the inventory bytes are still unchanged.
6. Assert the Practice open gate is false when `shop-entry-practice` has no enrolled PIN, and true only after enroll. The files from step 3 still exist when the gate is false.

### 5.4 Pending and skipped stubs

Include these stubs in the test file. They document work this specification does not pretend is already tested on device.

```swift
#if !os(iOS)
@Test(.disabled("NSFileProtectionComplete is enforced on iOS. Run filesCreatedWithCompleteProtection on an iOS simulator or device and record the result in the implementation pull request."))
func filesCreatedWithCompleteProtectionOnIOS() {}
#endif

@Test(.disabled("Pending: inject a face-rectangle request that throws. Assert fingerprint is nil, descriptor is not called, and vision-v2.bin is not created."))
func faceDetectorFailureRefusesFingerprint() {}

@Test(.disabled("Pending: no server membership check exists. Enable only when a reviewed server response says this signed-in user is a member of this shop, and assert a denied response does not open the shop directory."))
func serverMembershipAllowsBusinessScope() {}
```

The business-scope refusal itself is required now and is not skipped. Add an enabled test:

- `ShopScope.business` does not open and does not create a shop directory when no server membership result exists.
- A helper used by any future business entry point returns a blocked state. Local filesystem presence of `Shops/business-<uuid>/` is not membership.

## 6. Server-enforced shop membership

Device-local directories and on-phone PINs are not shop membership. Customer use requires a server that decides whether this signed-in user is a member of this shop, and the app must refuse the shop when that check fails or cannot be made.

This spec does not add that server. Required in the client until the server exists:

- `ShopScope.business` fails closed. It does not create or open `Shops/business-<uuid>/` merely because the UUID is known.
- Practice and local PIN shops stay labeled as on-this-phone prototype scopes. Do not add copy that calls them server-isolated or customer-ready.
- The implementation pull request states that customer use is blocked on the server check.

## 7. Preservation, rollback, and tests the author should report

- This specification is additive. It does not delete source documents, legacy shop files, or existing feature prints.
- Implement on the draft pull request's branch. Do not implement it by committing to `main`.
- Do not remove `ShopIsolationTests` methods. Adjust the Practice directory they point at if the live Practice path moves, and keep the isolation assertions.
- A failed copy stays on disk. Do not delete it and do not delete the root legacy file. A retry uses a new directory, as section 4.1 describes.
- Rollback of the code is reverting the implementation commit on the draft branch. The root files are still there. The `Shops/practice/` copy may remain. Removing either one needs a separate human approval.
- Report which tests ran, on which destination (Mac, iOS simulator, or device), and the result of section 5.2.

## 8. Open questions

These are not decided by this spec:

- Should on-device OCR of an uncropped frame stop as well, or only the feature print, color summary, and classifier tags? Required behavior today is the latter.
- Should a human authorize deletion of `vision-v2.bin` files written before this fix, after workers re-enroll with a valid crop? This spec keeps them.
- Is a 0.50 area cap too tight for a large package held close to the lens? The cap stays until a human records a different privacy bound.
- Who operates the server membership check, and which account is the member? That is a human decision. The client fails closed until it exists.

## 9. What this document does not do

It does not modify pull request #94, comment on it, or merge it. It does not run a live database migration. It does not claim the iOS app has been rebuilt with these checks. Verification in section 1 is source inspection of commit `8bfa3d7`.
