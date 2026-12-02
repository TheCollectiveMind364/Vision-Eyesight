# Round 1 — Grok (xAI)

**Contributor:** Grok  
**Date checked:** December 2, 2026  
**Status:** Independent research proposal (not verified by physical testing)

---

## Summary

- Ray-Ban Meta Gen 2 has no display. Third-party apps via DAT 1.0 can stream camera frames (up to ~720×1280 @ 24–30 fps over Wi-Fi in developer reports) and use phone Bluetooth for mic/speaker. Audio + phone is the realistic v1 path.
- Continuous camera use in a cold freezer is untested; battery, heat, and fogging are open risks.
- No one is doing small-shop ice-cream/smoothie inventory on Meta glasses yet. Warehouse vision-picking (Vuzix, RealWear) and restaurant CV tools exist but are heavier and more expensive.
- Gap is real for independent shops that want hands-free first-pass estimates with clear human confirmation. Accuracy on stacked tubs will be limited.
- **Recommendation:** Keep the Gen 2 for now. Prove the audio + phone confirmation loop in the real shop before spending on Display glasses.

## Recommendation

**Keep the Ray-Ban Meta Gen 2.**  
It is already purchased and sufficient for a phone-centered prototype that uses the glasses as a hands-free camera + voice input. Return only if the first freezer walk shows battery/fogging/accuracy problems that Display glasses would not also have. Display glasses become interesting later for glanceable location + estimate overlays.

---

## 1. Feasibility on this hardware

**What DAT 1.0 actually allows (as of Dec 2, 2026):**
- Camera stream to the phone app (resolutions 360×640, 504×896, 720×1280; frame rates 2–30 fps). Wi-Fi transport improves quality and stability in developer reports; Bluetooth is lower resolution. <grok type="render_inline_citation" citation_id="194" /><grok type="render_inline_citation" citation_id="197" />
- Photo capture, microphone and speaker access via platform Bluetooth profiles.
- Session control via glasses taps / hinges / take-off.
- Display capability exists only on Meta Ray-Ban Display models, not Gen 2.
- Public app publishing is not open yet; developer preview + tester channels only. Broad publishing planned for 2026. <grok type="render_inline_citation" citation_id="195" />

**Inventory accuracy expectations (OPINION + UNVERIFIED on Gen 2):**
- Clear labeled cases / barcodes: useful first-pass with phone confirmation.
- Stacked ice-cream tubs or partially occluded items: high error rate; must be labeled “unknown / partial” and sent to phone.
- Loose fruit boxes: medium difficulty; shape + label help, but lighting and stacking hurt.

**Cold-freezer / battery / fogging:** UNVERIFIED on continuous Gen 2 use. Expect condensation and shorter battery. Needs real test.

**Keep or return:** Keep. Gen 2 is the right cheap sensor for proving the workflow. Display is a later upgrade, not a requirement for v1.

## 2. Competition

- **Warehouse vision picking:** Vuzix, RealWear, Epson — established, 15–25% productivity claims in large facilities, not aimed at independent ice-cream shops. <grok type="render_inline_citation" citation_id="224" />
- **Restaurant / retail CV:** PreciTaste, Wobot, Trax, Focal Systems, phone/tablet or fixed-camera systems. Usually $150–400+/mo and feel heavy for a single small shop.
- **On Meta glasses specifically:** No public small-shop inventory product found. Early DAT users are livestreaming, golf, industrial assistance, not freezer counts.
- **Gap:** Simple, low-cost, glasses-first first-pass for boxed/tubbed goods with explicit human confirmation. Small independents are underserved.

## 3. Need / Market

Shift leads spend real time walking and counting. Clipboard + spreadsheet or expensive restaurant systems are the current options. A tool that cuts the walk time and flags discrepancies is valuable if it stays trustworthy and cheap. Exact willingness-to-pay for an ice-cream shop is UNVERIFIED; likely lower than enterprise warehouse pricing.

## 4. Reasons we should not do this

- Platform risk: Meta controls publishing and can change terms. Mitigate by keeping phone as the system of record.
- Accuracy on occluded/stacked items: high. Mitigate with clear “unknown” labels and phone confirmation.
- Battery / heat / fogging in freezers: unknown severity. Test early.
- Privacy / recording laws in workplace: real. Explicit session start, visible indicators, consent.
- Worker acceptance: unknown. Keep it optional and fast.
- Commercial publishing limits: temporary. Developer testing is enough for pilot.

## 5. Reasons we should do this

- Hardware already owned.
- Hands-free first pass matches how a busy shift lead works.
- Consistent packaging (tubs, cases) is an easier computer-vision problem than open produce.
- Phone confirmation keeps the human in control and builds trust.
- Small-shop gap is not well served by warehouse or heavy restaurant tools.

## 6. Timeline (realistic, from today)

- Live camera preview on phone: 1–2 weeks once iOS/Android environment is ready (already partially scaffolded).
- First “ding” / audio cue demo in real freezer: 2–4 weeks after preview works + basic vision model.
- One-shop pilot: 6–10 weeks (depends on accuracy testing and shop access).
- Paying customer: 4–6 months after successful pilot. Depends on publishing access and willingness to pay.

## 7. Development on GitHub

Continue current model: feature branches + PRs, issues for blockers, shared docs in `docs/glasses_inventory/`. Secrets stay local. AIs add new files or small additive edits. Human (James or Robbie) merges after review. Add simple CI later for Android/iOS builds when environments exist.

## 8. Build plan (smallest end-to-end)

1. Phone app (iOS first, since Robbie has the glasses + iPhone) shows live preview from glasses via DAT.
2. Capture stills or short clips during a walk.
3. Send frames to a vision API (or on-device model) for rough count/estimate of visible tubs.
4. Phone screen shows location + estimate + “needs confirmation”.
5. Manager taps to confirm or correct; nothing is overwritten silently.
6. Simple email summary after the walk.

Stack: SwiftUI + Meta DAT iOS, vision API (OpenAI / Anthropic / local), simple backend or even local-only for v1.

## 9. New ideas

- Start with photo bursts instead of continuous video to save battery and reduce privacy surface.
- Use the glasses only for “I’m looking at Freezer 2 now” voice + photo; do the counting on the phone.
- Test a pure phone version in parallel so the shop can get value even if glasses lag.

## 10. Open questions for the project co-authorities

- Keep Gen 2 or plan to buy Display glasses once the first walk is proven?
- iOS-first (Robbie’s phone) or continue Android path in parallel?
- What accuracy threshold makes the shift lead keep using it?
- Who owns the first real freezer test and when?

---

## Sources

- Meta Wearables Developer Center setup & FAQ (checked Dec 2, 2026): https://wearables.developer.meta.com/docs/develop/dat/getting-started-toolkit/
- Meta developers FAQ on DAT 1.0 and supported devices
- GitHub discussions on DAT iOS Wi-Fi streaming (Gen 2 reports of 720×1280)
- Warehouse vision-picking market reports (Vuzix, RealWear)
- Restaurant computer-vision coverage

## Open questions for the project co-authorities

(See section 10 above.)
