# INV-14 device check addendum — 2026-12-13

For the human checklists in the issue #68 research note. This addendum does not replace that note. No device was run while writing it.

## What changed for the person holding the phone

- A unique barcode or SKU in `Shops/business-<id>/collective-inventory.json` can name the product. Stock does not change until the existing confirm step.
- Label text shows a ranked list. The person taps a candidate or "None of these". OCR is never a confirmed identity.
- With no verified business selected, including offline mode, matching says to select a business. Search and manual count still work. No candidate ids are shown.
- The live barcode scanner is still in the app. This change does not remove it. It also does not turn it on if a later build has switched it off. A live scan has no photo, so it does not continue into label OCR. The "Choose a product label photo" path reads a barcode from that still photo first, then label text when the barcode is not a unique hit.
- The iPhone camera purpose text is: "The camera is used on this device to read barcodes and product labels. Photos are not stored or sent." That wording is pending privacy review.

## Still for a person to record

Robbie's folding iPhone, and an Android phone with James or another tester. For each: device, OS, commit, business or offline, and whether a scan changed a quantity by itself (it should not). Fold, unfold, and fold during a scan are observations, not a predicted result. The seeded catalog still has no barcodes, so a tester adds a test product in the business file or uses a build that already has one. Do not use a real customer's stock.
