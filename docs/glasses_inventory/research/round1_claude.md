# Round 1 — Claude (Anthropic) — Glasses-First Inventory Research

**Date:** November 30, 2026
**Prompt:** `docs/glasses_inventory/MASTER_RESEARCH_PROMPT.md`
**Status:** Proposal / research. Nothing here has been built or tested on hardware. Sources were checked on 2026-11-30 unless noted. Lines marked OPINION are my judgment, and lines marked UNVERIFIED still need confirming.

---

## Summary

- **The plan is technically possible on Gen 2 today.** Meta's Device Access Toolkit (DAT) reached a stable 1.0 release, rolling out from Sept 30, 2026, and it supports Ray-Ban Meta Gen 1 and Gen 2. Apps get the camera stream, photo capture, microphone and speaker.
- **The hard limit is image quality, not access.** Live video reaches the phone over Bluetooth Classic at a maximum of 720×1280 and 30 fps. Quality drops automatically when bandwidth is tight. That's good enough to read labels and spot missing cases, and weak for judging how full a tub is.
- **Gen 2 has no screen.** Every bit of feedback has to be audio: the "ding", spoken prompts and voice commands. That's fine for the concept. Confirmations happen on the phone.
- **The need is real and already validated by money.** Starbucks rolled out NomadGo's computer-vision counting. Augmodo raised $37.5M for wearable shelf scanning. Marble (YC S26) is doing CV and voice inventory for restaurants. **No one I found ships this on Meta glasses for small food shops.** That's the gap.
- **Recommendation: keep the Gen 2.** OPINION: it's the cheapest supported DAT device, and Gen 3's main gains (better mics, +1 hour of battery, smaller camera) don't change what an app can do.

## Recommendation

Keep the glasses. Build in this order: a phone app with live preview, then a "walk the freezer and get a ding" demo using snapshot photos plus a cloud vision model, then a one-shop pilot (the Utah ice cream parlor).

Set a go/no-go checkpoint after the freezer demo. If labeled cases can't be identified reliably at a normal walking pace, change to a **hybrid**: the glasses do hands-free capture and audio prompts, and the counting happens on photos taken at key spots (shelf-by-shelf snapshots), not from continuous video.

---

## 1. Feasibility on Ray-Ban Meta Gen 2

**What the platform gives us**
- Meta's FAQ says DAT is out of developer preview: "Wearables Device Access Toolkit 1.0" began rolling out Sept 30, 2026. Supported devices include Ray-Ban Meta (Gen 1 and Gen 2). https://developers.meta.com/wearables/faq/
- Capabilities: video streaming, photo capture, microphone and audio. One integration covers both display and non-display glasses. (Same FAQ.)
- The developer docs say only DAT can use the glasses' camera or capture mic audio. Topics covered include permissions, camera photo/video streaming, microphone (HFP) audio, speaker playback, IMU sensors, device discovery, and a **Mock Device Kit** for testing without hardware. https://wearables.developer.meta.com/llms.txt?full=true
- Requirements: Android 10+ or iOS 15.2+, the same as the Meta AI app. Glasses software must be v20+ for Ray-Ban Meta. Developer Mode is enabled in the Meta AI app. https://wearables.developer.meta.com/docs/develop/dat/getting-started-toolkit/ and https://wearables.developer.meta.com/docs/getting-started-toolkit
- Meta now ships a **DAT plugin for AI coding tools** (`search_dat_docs`) and recommends installing it before asking an AI to write DAT code. This applies directly to us. (Getting-started page above.)

**Limits that matter for inventory**
- Stream resolution tiers: LOW 360×640, MEDIUM 504×896, HIGH 720×1280. https://wearables.developer.meta.com/docs/develop/dat/telemetry/
- The stream is capped at 720p/30fps because it runs over Bluetooth, and it is automatically reduced when bandwidth is limited. https://www.uploadvr.com/meta-wearables-device-access-toolkit-public-preview/
- Meta's own Android guide says asking for lower resolution or frame rate can give *higher* visual quality, because there's less compression loss. https://wearables.developer.meta.com/docs/build-integration-android/
- A photo can be captured during an active stream (`capturePhoto`). UNVERIFIED: whether that photo is full 12 MP or the stream resolution. **Test this first.** It decides whether label reading works.
- A third-party Flutter wrapper notes that on the first stream the phone may join the glasses' Wi-Fi access point, so the phone's internet then runs over cellular. That matters for cloud uploads in a basement freezer with weak signal. https://pub.dev/documentation/flutter_meta_wearables_dat/0.7.2/ (UNVERIFIED for Android/Gen 2.)
- No display on Gen 2. The display SDK is only for Meta Ray-Ban Display. https://developers.meta.com/blog/build-for-display-glasses/
- The Gen 2's battery is rated at 8 hours, but that's mixed use. UNVERIFIED: runtime with continuous camera streaming, which is likely far shorter. **Measure it.**
- Cold freezers (around −10 °F to 0 °F) are likely to cause lens fogging when walking back out, and lithium batteries lose capacity in the cold. OPINION: keep each freezer pass short (under 2–3 minutes) and test it.

**Accuracy (OPINION, to be tested)**
- (a) Labeled cases, barcodes and printed product names: **good**, if the worker pauses about 1 second per shelf and the app takes snapshots.
- (b) Loose fruit boxes of one type: **medium.** Counting visible boxes works, but stacked or hidden ones don't. Use "last count ± expected usage" and only ding on big mismatches.
- (c) Ice cream tub fill level: **poor at 720p** from head height. Use the POS-based estimate and have the worker say "half" or "quarter" by voice.

**Keep or return?** Keep. Gen 3 starts at $449 against $379 for Gen 2, and the upgrade is mostly cosmetic plus a better mic array. Meta Ray-Ban Display (with a screen and DAT display support) would let us show counts in the lens, but it costs about $799 and isn't needed to prove the idea. Phones and tablets (NomadGo's approach) give better images, but they lose the hands-free point.

## 2. Competition

| Company | Form factor | What it does | Evidence |
|---|---|---|---|
| **NomadGo** | Handheld tablet with CV, 3D spatial mapping and AR | Automated counts. Starbucks rollout; counts happen 8× more often | https://www.geekwire.com/2025/starbucks-rolls-out-automated-counting-tech-for-inventory-with-help-from-seattle-area-startup/ , https://restauranttechnologynews.com/2025/09/starbucks-deploys-ai-and-ar-to-speed-inventory-counts-from-hours-to-minutes |
| **Augmodo** | Wearable "Smartbadge" | Passive shelf scanning in retail. Raised $37.5M. CEO publicly says smart glasses are a long-term fit | https://www.geekwire.com/?p=883224 |
| **Marble** (YC S26) | CV, voice AI and agents | Restaurant back office. Claims 90% faster counts and 99% accuracy (company claim) | https://runtimewire.com/article/marble-ai-restaurant-back-office-yc-s26 |
| **METAshelf** | Handheld CV and AR | QSR inventory counts | https://www.qsrmagazine.com/sponsored_content/why-manual-inventory-counts-are-a-thing-of-the-past-2/ |
| MarketMan, MarginEdge, Restaurant365, WISK | Software, manual or scale-assisted counts | The incumbents a shop already pays for | pricing below |

**On Meta glasses specifically:** I found no inventory product built on DAT. Early DAT partners have been Disney, Twitch, HumanWare and Microsoft. https://www.auganix.org/?p=17923 . UNVERIFIED that none exists, so Grok and ChatGPT should search again.

**Our gap (OPINION):** small independent shops and franchisees (1–10 locations) that won't buy enterprise tablets. Hands-free, voice-first, cheap, and it plugs into the POS they already use (Square, Toast or Clover). The big risk is that NomadGo, Augmodo or Marble adds glasses support. Augmodo is already hinting at it.

## 3. Need and market

- Manual counts average about 80–85% accuracy. https://www.fastcasual.com/blogs/3-ways-ai-is-revolutionizing-inventory-management/
- Counting is widely described as one of restaurants' most time-consuming and least-liked tasks. https://foodondemand.com/10212025/ai-steps-in-to-automate-one-of-restaurants-most-dreaded-tasks/
- What shops already pay per location per month: Square Restaurant Inventory by MarketMan +$99 (https://squareup.com/us/en/inventory-management/restaurants); MarketMan $239 (G2 listing); MarginEdge $350 (https://www.marginedge.com/pricing); Restaurant365 from about $249–$689.
- OPINION on price: $49–$99 per location per month on top of their POS, glasses bought by the shop (around $379), with a free 30-day pilot.

## 4. Reasons NOT to do this

| Risk | Severity | Mitigation |
|---|---|---|
| **Platform dependency:** Meta controls DAT, its terms and distribution | High | Keep the app provider-neutral (the repo already plans `device/meta` as one adapter). Phone-camera fallback mode. |
| **Image quality over Bluetooth (720p max)** | High | Snapshots, not continuous video. Label/barcode-first. Voice confirmation. |
| **Battery and cold** | Medium | Short passes, measured runtime, charging-case swaps |
| **Recording workers or customers:** privacy and employment law | High | Back-of-house only, visible recording state, written notice, legal review before the pilot (already required in the MVP doc) |
| **Food-safety and hygiene:** glasses in a kitchen | Low–Medium | Wipe-down procedure. Counting happens in storage, not prep. |
| **Well-funded competitors** | High | Niche focus (small shops), speed, price |
| **Meta's commercial-use and publishing terms for DAT apps** | Unknown | UNVERIFIED. Read the Wearables Developer Terms before charging customers. |
| **Time and solo capacity** | Medium | Smallest-possible MVP. AIs write code, James tests on hardware. |
| **Accuracy disappointments** | Medium | Position it as "assisted count with dings", not "automatic count" |

## 5. Reasons TO do this

- The pain is proven, and big brands pay to remove it (Starbucks and NomadGo).
- Hands-free is a real difference, because workers carry boxes in freezers.
- The SDK is stable (1.0), and our device is officially supported.
- The cost to prove it is low: glasses we already own, a phone, and a cloud vision API.
- The first pilot site is already identified (the Utah ice cream parlor).
- The same app foundation carries over to warehouse and home-health ideas already in the repo.

## 6. Timeline (OPINION; part-time, AI-assisted)

| Stage | Duration | Depends on |
|---|---|---|
| Meta developer account, app registered, CameraAccess sample running with Mock Device Kit | 1 week | James creates the developer account and installs Android Studio |
| (a) Live preview from the real Gen 2 on the phone | 1–2 weeks | Glasses delivered, firmware v20+, Developer Mode |
| (b) "Ding" demo: snapshot → vision API → spoken result in a real freezer | 2–4 weeks | Photo resolution test, vision-model choice |
| (c) One-shop pilot (inventory list, last count, ding on mismatch, email summary) | 6–10 weeks | Shop owner's agreement, legal/notice review, POS access |
| (d) First paying customer | 4–6 months | Pilot results, Meta commercial terms, pricing |

## 7. Development on GitHub

- **One branch per contributor and task:** `claude/...`, `grok/...`, `chatgpt/...`. Each opens a **pull request** into `main`, and **only James merges.** Turn on branch protection for `main`. The governance doc already flags that it's off.
- **GitHub Issues are the task board.** One issue per milestone from `collective_vision_android_mvp.md`, with labels `research`, `android`, `backend`, `needs-hardware-test`, `decision-for-james`.
- **Research rounds** go in `docs/glasses_inventory/research/` using the master prompt, with one consolidated file per round.
- **CI:** a GitHub Actions workflow that builds the Android debug APK on every PR, so James can download and install it on his phone without setting up a toolchain each time.
- **Secrets:** the Meta app ID and client token go in `local.properties` (git-ignored) and GitHub Actions secrets, never in files.
- **Hardware tests:** only James can run them. Record results in `docs/glasses_inventory/hardware_test_log.md` with the date, firmware and app versions, and pass/fail. That's the evidence the governance doc requires.
- **Access:** as of this commit, Claude's GitHub app could read this repo but not push (see the note at the end). Install the Claude GitHub App on the repository owner's account so Claude can open PRs like the others.

## 8. Smallest end-to-end prototype

1. Android (Kotlin), starting from Meta's CameraAccess sample, which is already pinned in `apps/collective-vision-android/README.md`.
2. The worker says "start count" or presses a button in the app. The app streams at MEDIUM and takes a snapshot each time the worker pauses (use the IMU to detect head-still) or says "shelf".
3. The snapshot goes to a multimodal vision model (Claude, GPT or Gemini vision API) through our backend, with the shop's item list and last counts in the prompt. It returns JSON: items seen, estimated counts, confidence.
4. The app compares against expected stock. On a mismatch above the threshold, it plays a ding and speaks: "Strawberries: expected 6 boxes, I see 3. Confirm?" The worker answers by voice.
5. At the end, the app saves the count and emails a summary (start with a simple email API).
6. Later: POS integration (Square, Toast or Clover APIs) for recipe-based depletion. That's the horchata example.

## 9. New ideas

- **Receiving check:** look at a delivery invoice, then at the boxes, and ding if a case is missing. The value is high and the images are easy (printed labels).
- **Expiry/rotation dings** from date labels (FIFO).
- **Voice-only fallback count:** even with no vision, "strawberries six" spoken while walking already beats a clipboard. Ship that first if vision accuracy lags.
- **QR shelf tags** as location anchors (already suggested in the ice cream spec). They make vision far more reliable.

## 10. Open questions for James

1. Keep the Gen 2? (I recommend yes.)
2. Who creates and owns the Meta developer account? (It's needed before any code runs on the glasses.)
3. Is the Utah ice cream parlor confirmed as pilot site #1, and which POS does it use?
4. Budget for cloud vision API calls during the pilot? (OPINION: probably under $50/month at pilot scale; UNVERIFIED.)
5. Approve branch protection and the PR-only workflow for all AI contributors?

## Sources

All sources are cited inline above and were accessed 2026-11-30.

---

**Contributor note:** This file was written by Claude on Nov 30, 2026 in a cloud session. That session could read the repository, but GitHub refused pushes because the Claude GitHub App wasn't installed for the repository owner. The file was delivered to James to commit, or to be pushed once access is granted.
