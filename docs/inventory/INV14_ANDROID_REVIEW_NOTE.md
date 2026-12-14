# INV-14 Android review screen — 2026-12-14

Android counterpart of the iOS review flow in draft PR #112, stacked on draft PR #109. It does not replace `INV14_IDENTIFICATION_IMPLEMENTATION_NOTE.md` or `INV14_DEVICE_CHECK_ADDENDUM.md`. No device was run while writing it.

## What the person holding the phone sees

- **Scan barcode** (the existing Play services scanner, unchanged): the decoded value is matched only against `Shops/business-<id>/collective-inventory.json` under `filesDir` for the selected business. A unique barcode or SKU names the product and fills the search field. Stock does not change.
- **Read product label** (the existing still-photo OCR, unchanged): label lines become a ranked list of candidates with their suggestion percentage. The person taps one, or "None of these — search manually". A pick fills the search field and says stock is unchanged. OCR is never shown as a confirmed product.
- No match, OCR failure, empty text, or no verified business (including offline mode) shows a "Search manually" button. Search, add product, and the existing count and approval steps are unchanged.

## Where the business comes from

`ActiveTenantSession` holds the signed-in user id and the selected business in memory for the app process. It is set when the account screen selects a business and cleared on "Continue in offline mode". It is not written to disk and is not an authorization; the server still checks membership on every online request.

## Differences from iOS, on purpose

- **No barcode read from the still photo.** iOS #112 reads a barcode from the chosen photo before OCR. On Android that needs a new image path into the on-device barcode API. Draft PR #104 routes every still-photo and camera path through `FramePrivacyGate`, so that step waits on #104 rather than adding an ungated path here.
- The Android live scanner hands the app a decoded value, not a frame, so a live scan never continues into label OCR. Same as iOS.

## Not changed

Camera capture, face blur, live counting, `RealInventoryDetector`, the result contract, `TenantBoundCatalog`, and the Smith's seed. No photo is kept or sent. No stock write, no server call.

## Still for a person to record

On an Android phone with James or another tester: device, Android version, commit, business or offline, and whether a scan or a pick changed a quantity by itself (it should not). The seeded catalog has no business file, so a tester adds a test product to the business file or uses a build that already has one. Do not use a real customer's stock.

## Addendum — 2026-12-14

The "Not changed" list above describes this review note as it was written. A later change adds on-device face blur for the Android glasses preview and the label photo before text recognition. It does not add live counting, an object detector, or a stock write. What is and is not covered is in `apps/collective-vision-android/FACE_BLUR.md`. The paragraphs above are kept.
