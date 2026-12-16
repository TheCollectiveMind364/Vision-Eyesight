# Store recognition test: Smith's Woods Cross, December 13, 2026

**Prepared by:** Claude (Claude Code) for Robbie, from issues #82, #85 and #67 and PR #91.
**Device:** Robbie's iPhone with Ray-Ban Meta Gen 2. Branch `ai/claude/ios-parity-fixes` (PR #92).

## What this test is (and isn't)

| | Status |
|---|---|
| **A. Recognition test.** Which of the 40 test-catalog products does the app identify from the glasses camera, by label (on-device text reading) or barcode? | **Running Dec 13** |
| **B. +1 per physical item (#82, "choice B")** | **Not running.** It's blocked by #82's own safety gate: no approved physical-object detector feeds the tracker yet, and face blur before display isn't implemented (#85). |
| Android glasses test | Not running. PR #86's DAT stream still needs real-glasses validation. |

Test A is **identity only**. It doesn't count quantities, write to inventory, or sync anything. Results stay on the phone until Robbie shares them.

## Before going (at home)
1. Charge the glasses and the iPhone. Bluetooth streaming drains both.
2. The app install expires around **December 18**.
3. Open the app: **Continue in offline mode**, or sign in. Sign-in isn't needed for this test.
4. On the **Vision** tab, check the card says **Registered with Meta** and **Ready: (glasses)**.
5. Set the video quality to **Medium**. High may not stream over Bluetooth.

## Privacy in the store
- Nothing is recorded, saved or uploaded. Frames are read on the phone and thrown away.
- **Faces aren't blurred** on the preview yet (an open requirement in #85). Point the glasses at **shelves and products, not people**. Pause between aisles.
- If staff ask, explain it's a product-recognition test with no recording. Leave if asked. Don't film checkout areas or other customers.

## Steps
1. **Count** tab → **Test checklist** shows what to look for (sodas, chips, cereal, dairy, frozen, produce, paper towels, meat, plus contact solution and pomelo).
2. Keep **Whole Store** selected → **Turn On** (camera) → **Start Live Count**.
3. For each product you find:
   - Hold the **front label** about **a foot away**, steady, for **3–5 seconds**, in good light.
   - If nothing ticks, try the **barcode** (back or bottom) for 3–5 seconds.
4. Watch the **Identified** section and the checklist tick off. Unknown barcodes show as "Unknown barcode …". That's expected and useful, because it gives us real UPCs to add.
5. Note the gray **size · fps** label next to LIVE now and then. It tells us how much video is arriving.
6. When done: **Finish** → **Share Test Results** → send them to James (and to me).

## What to note by hand
- Products the app **missed** even with a steady, close label: which side, and the lighting.
- Any **wrong** match, where it named a different product.
- Whether the video froze or stopped, and the **size · fps** reading.

## Known limits going in
- **Pomelo** has no printed text. It can only match through a sticker barcode or PLU, and stickers usually aren't in the catalog.
- The test catalog has **no real barcodes** yet. Barcode reads of catalog products show as "Unknown barcode", and OCR is what matches catalog names. The shared results list those barcodes so they can be added.
- Label matching is fuzzy (threshold 0.45). Store-brand "Kroger …" items may match each other.
- Bluetooth video is lower quality than Wi-Fi. Wi-Fi needs a paid Apple Developer team.

## Addendum — 2026-12-14

This note is the December 13 iOS store test. Its "faces aren't blurred" line describes that test. A later Android change blurs glasses preview frames and label photos before display or text recognition on Android only. It does not change the iOS result recorded above, and it does not say the moto g performance target was measured. See `apps/collective-vision-android/FACE_BLUR.md`.
