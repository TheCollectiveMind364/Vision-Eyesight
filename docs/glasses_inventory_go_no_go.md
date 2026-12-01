# Collective Vision — Glasses Inventory Go / No-Go

**Author:** Grok (xAI)  
**Date:** November 30, 2026  
**Hardware purchased:** Ray-Ban Meta Gen 2 (owner confirmed purchased; not yet paired or tested in this repo)  
**Pilot:** Small-scale inventory, starting with the Utah ice cream shop concept  
**Status:** Research brief + reusable prompt. Not a claim that the product works. Do not cancel the order based on this document alone.

Related files:
- [docs/collective_vision_android_mvp.md](collective_vision_android_mvp.md)
- [docs/collective_vision_hardware_handoff.md](collective_vision_hardware_handoff.md)
- [docs/utah_ice_cream_inventory_app.md](utah_ice_cream_inventory_app.md)
- [docs/connection_flow_meta_glasses.md](connection_flow_meta_glasses.md)
- [apps/collective-vision-android/](../apps/collective-vision-android/)

---

## Verdict (today)

**Do not cancel the Gen 2 order.** The glasses are a valid camera-and-voice sensor for a phone-based inventory prototype. They are **not** a finished warehouse computer.

What is realistic in the next 2–6 weeks, if DAT registration and Android build go through:

1. Pair Gen 2 to the Motorola Android phone through the Meta AI app.
2. Stream the glasses camera into a Collective Vision Android app using Meta's official Device Access Toolkit (DAT) and the CameraAccess sample.
3. Capture a still or a short clip of a freezer, tub, or shelf.
4. Send that image to one AI provider and get back a labeled guess (product name, rough count, confidence, uncertainty).
5. A human confirms or corrects the guess. The confirmed row is the inventory record.

What is **not** realistic yet, and must not be promised:

- Exact counts of hidden, stacked, or occluded stock from a glance.
- Barcode-grade scanning as the primary path (the consumer camera is not a purpose-built scanner).
- On-glasses display of counts. Gen 2 is displayless. The phone is the screen unless you later buy Meta Ray-Ban Display.
- Production publishing to the public. DAT 1.0 exists (rolling out from September 30, 2026), but several capabilities stay experimental and Meta has limited who can publish.
- Treating visual estimates as accounting value, food-safety logs, or reorder purchase orders without a human.

**Recommendation:** Keep the glasses. Spend the next week proving one loop: look → photo → AI guess → human confirm → saved count. Kill or narrow the idea only if that loop fails on the real freezer after a fair test.

---

## Reusable master prompt

Paste this into Claude, Grok, or ChatGPT whenever a new research or build pass starts. Update the "Current facts" block; do not delete prior findings.

```
You are a contributor to The Collective / Collective Vision.
Repo: github.com/TheCollectiveMind364/Future-Endeavors (private).
Owner authority: James Robert Berry. Collaborator with write access: Robert (rudzi213).
Hardware: Ray-Ban Meta Gen 2, purchased. Phone: Motorola, Android 16 reported.
Pilot: small-scale inventory (ice cream shop first). Glasses are a sensor. The phone is the app. Humans confirm every count that changes stock or money.

Rules:
- Read docs/glasses_inventory_go_no_go.md, docs/collective_vision_android_mvp.md, and docs/utah_ice_cream_inventory_app.md before proposing work.
- Label every claim Verified, In progress, Proposed, Blocked, or Completed with evidence.
- A document is not a working app. A mock preview is not a physical glasses test.
- Never commit Meta application IDs, client tokens, or provider API keys.
- Do not overwrite or delete existing files. Add a new file or a clearly marked section.
- Work on a branch named ai/<your-name>/<short-topic>. Open a pull request into main. Do not push straight to main.
- Camera stays off until the user explicitly starts a session. Show recording state. One-tap stop.
- Do not invent hidden inventory. Say "not visible" when stock is occluded.
- Do not use public web prices as the shop's cost. Do not claim regulatory approval.

Your job this pass (pick one and finish it):
1. Research: update competition, DAT capability, or kill-criteria with dated sources and links.
2. Build: advance the Android CameraAccess integration one milestone only (mock preview OR physical preview, not both plus AI).
3. Product: write the ice-cream pilot script (locations, items, confirm UI, what "done" looks like on one freezer).

Return:
- What you changed (paths).
- What is now verified vs still unknown.
- The single next human action.
- Whether the go/no-go verdict should change, and why.
```

---

## Can these glasses do inventory?

Sources checked November 30, 2026:

- Meta Wearables FAQ: https://developers.meta.com/wearables/faq/
- DAT integration overview: https://wearables.developer.meta.com/docs/develop/dat/build-overview/
- DAT known issues (updated Nov 5, 2026): https://wearables.developer.meta.com/docs/develop/dat/knownissues/
- Android SDK README: https://github.com/meta/meta-wearables-dat-android
- CameraAccess sample: https://github.com/meta/meta-wearables-dat-android/tree/main/samples/CameraAccess

| Need | On Gen 2 + DAT? | Notes |
|---|---|---|
| See what the wearer sees | Yes | Camera stream and photo capture into the phone app. Meta says it does not receive that third-party stream. |
| Hands-free start | Partial | Session starts from the phone app. User can pause/stop from the glasses (tap, remove, close hinges). |
| Talk to the app | Partial | Speech recognition exists in the SDK and can be tested with MockDeviceKit. In-stream PCM audio with the camera is experimental and not for production publishing. Beamformed Bluetooth mic is the wearer's voice, not a room mic. |
| Show the count on the lens | No | Gen 2 has no display. Answers go to the phone speaker or a later display model. |
| Run the AI on the glasses | No | Inference runs on the phone or a server. Glasses are the camera. |
| Reliable high-res stream | Unproven here | Community reports on DAT 0.8 (June 2026) showed ~720×1280 at ~30 fps over Wi-Fi on Gen 2, with freezes; Meta attributed some corruption to a firmware i-frame bug. Bluetooth is lower resolution. We have not measured our pair. |
| Background always-on camera | No | Do not design for covert or always-on capture. SDK background behavior is limited; our policy forbids it anyway. |
| Publish on an app store for every shop | Not yet | Developer preview / partner publishing. Fine for our own pilot. Not fine as a "ship to customers next month" plan. |

**Fit for a 20-item ice cream back room:** good enough to try.  
**Fit for a 10,000-SKU warehouse replacing Zebra or Vuzix:** no. Wrong device class.

---

## Competition (who already does "glasses + inventory")

Nobody serious is betting a warehouse on consumer Ray-Bans. The category exists on rugged headsets plus workflow software.

| Player | What they actually sell | Why they matter |
|---|---|---|
| Vuzix (M400 and later) | Lightweight industrial glasses, voice, camera. Warehouse picking is a stated use. | Closest "glasses on the floor" incumbent. Hardware is hundreds to low thousands of dollars, not a $300 consumer pair. |
| RealWear (Navigator 500/520) | Voice-only rugged "head-mounted tablet," often used with remote assist and task software. IP66, loud environments. | Wins where Ray-Bans fail: dust, noise, all-shift battery, drop rating. |
| TeamViewer Frontline (xPick, xMake) | Software for vision picking and make-to-order, on partner glasses, with SAP/Oracle/WMS hooks. | This is the workflow we would be rebuilding. They already have the WMS integrations. |
| Zebra | Handheld scanners and Android computers. RealWear lists them as a top rival. | Default tool in shops today. Our pilot must beat a phone + notepad, not beat Zebra on day one. |
| Google Glass Enterprise, Rokid, Epson Moverio, Iristick, AMA XpertEye | Prior enterprise AR waves. | Proof the job exists. Also proof many hardware cycles died. Do not copy their enterprise price or sales motion. |

**Gap we can honestly claim:** a cheap, normal-looking pair of glasses plus a phone, for a tiny shop that will never buy a $2,000 headset or a WMS. The product is "confirm what I am looking at and write it down," not "replace the warehouse system."

**Gap we cannot claim:** first glasses inventory product, barcode accuracy, or hands-free HUD counts.

---

## Reasons to do this

1. The painful moment is real. Counting a freezer while holding a phone, a clipboard, or both is slow, and small shops skip counts.
2. Gen 2 is purchased. The expensive unknown is no longer "can we get hardware." It is "can we close one loop."
3. DAT is a supported 1.0 SDK (from September 30, 2026), with an official Android sample, MockDeviceKit, and camera streaming. We are not jailbreaking the glasses.
4. Human confirmation makes a weak vision model usable. The AI proposes; the person accepts. That is a product even at 70% first-guess accuracy.
5. One shop, one room, ~20 SKUs is a fair test. Success or failure will be obvious in days, not quarters.
6. The same capture loop later serves the restaurant and warehouse notes already in `AI_Intergation_Meta_Sight/`. Do not build those until the ice cream loop works.

## Reasons not to do this

1. **Displayless.** Staff cannot see the count without looking at the phone or hearing it. Much of the "glasses magic" is gone. If the phone must come out for every confirm, a normal camera app may be faster.
2. **Vision will be wrong** on frost, glare, identical tubs, partial tubs, and stacked lids. If we skip the confirm step, we will corrupt inventory.
3. **Meta platform risk.** Firmware bugs (camera dead until reboot after some OTAs; stream freezes), SDK minimum-version kills, experimental APIs that cannot ship, and publishing still gated. Our app can break on a glasses update.
4. **Battery and session friction.** A count that needs a charged pair, the Meta AI app, Developer Mode, Bluetooth, and a running phone session will get abandoned mid-shift.
5. **Privacy.** A camera in a shop sees staff and, if pointed wrong, customers. Utah notice rules and our own legal doc (`docs/legal_compliance_and_authority_signoff.md`) require a visible session and a narrow purpose. A back room is the right first room. The counter is not.
6. **Competition is solved at the high end.** If the real ambition is warehouse picking, buy Vuzix or Frontline later. Do not spend a year pretending Gen 2 is that product.
7. **No WMS, no barcode database, no supplier costs** in the repo. An AI label is not an inventory system until items, locations, and on-hand quantities exist as data.
8. **Three AIs writing specs** has already outrun the code. More research docs without a camera preview is a reason to stop writing and build.

## Kill criteria (cancel or park the glasses path if any of these hit)

Measure on the purchased Gen 2, in the actual shop light, within 14 days of pairing:

1. Cannot get a stable live preview for 3 minutes after following Meta's CameraAccess steps and one firmware reboot.
2. A human cannot tell two common tubs apart in the captured photo (blur, frost, or resolution).
3. End-to-end (look, capture, guess, confirm, save) is slower than typing the count on the phone with no glasses.
4. Staff refuse to wear them for a 10-minute count.
5. Meta developer registration is blocked in our region or on our account.

If 1 or 5 hits, park glasses and ship a phone-camera version of the same confirm loop. The inventory product does not depend on Meta.

---

## Timeframe

| Window | Outcome | Depends on |
|---|---|---|
| This week | DAT app created. Official CameraAccess sample runs on the phone with MockDeviceKit, then on the real Gen 2. | Human creates the Meta project and pastes nothing secret into Git. |
| Next 1–2 weeks | Collective Vision shell: Connect, Start session, Preview, Capture, Stop. One photo saved on device. | Android Studio on a machine that can build SDK 36. |
| Weeks 2–4 | One freezer script: 10 known items, AI guess, human confirm, local list. No cloud required for the first demo. | A model API key kept off the device repo, or an on-phone model if quality is acceptable. |
| Month 2 | Only if the loop is faster than paper: locations, receiving, waste, reorder note. | Shop owner (Robbie) verifies the real layout. |
| Not this quarter | Public app, multi-shop, warehouse, HUD, automatic ordering, offline mesh. | Do not schedule these. |

---

## How to build it on GitHub (efficient path)

1. **One trunk, three branches.** `main` stays protected. Each AI uses `ai/grok/`, `ai/claude/`, `ai/chatgpt/` plus a short topic. Open a PR. A human merges.
2. **One milestone per PR.** Next milestone is only: Gradle project that wraps Meta's CameraAccess sample and shows a preview. No inventory UI in that PR.
3. **Shared prompt.** The block above is the contract. Put task-specific asks in the PR body, not in a new philosophy doc.
4. **Issue #2 stays the checklist** ("Build Collective Vision Android MVP for Ray-Ban Meta Gen 2"). Check a box only with a device, OS, firmware, SDK version, and what happened.
5. **Secrets.** `local.properties` (gitignored) holds `mwdat_application_id` and `mwdat_client_token`. Never the PR.
6. **Code before more architecture.** Hive Brain, Black Out, and universal venue docs stay as-is. They are not on the critical path to the first freezer count.

Suggested ownership:

| Track | Who | Done when |
|---|---|---|
| Meta developer project + Developer Mode on the phone | Human | App ID exists locally |
| CameraAccess brought into `apps/collective-vision-android` | Next AI with a build machine | App installs, mock preview runs |
| Ice cream item list + confirm screen | After preview works | 10 items, photo attached, human yes/no |
| Competition and kill-criteria refresh | Any AI, weekly | This file updated with a dated section, not a rewrite |

---

## Market need (honest)

Small food shops under-count because counting is annoying, not because they lack AI. The need is a **faster honest count**, not a smarter guess. Glasses help only if they remove the "hold the phone up" step. If they do not, the need still exists and the right product is a phone camera with the same confirm screen.

Enterprise need is already served (Vuzix, RealWear, Frontline, Zebra). Do not pitch Collective Vision as that.

---

## What Grok will not claim

- The Gen 2 pair in hand has been tested. It has not.
- Inventory AI accuracy. Not measured.
- That publishing to other shops is available. It is not, for us, today.
- That this research brief replaces `docs/utah_ice_cream_inventory_app.md`. That file remains the product spec. This file is the go/no-go and the prompt.

## Single next human action

Create the DAT project at https://wearables.developer.meta.com (or https://developers.meta.com/wearables/), turn on Developer Mode in the Meta AI app (tap the version number five times), pair the Gen 2, and tell the repo the pairing worked or the exact error. Do not paste the client token into chat or Git.
