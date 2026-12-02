# Glasses-First Inventory Brief: Claude (Dec 1, 2026), with a cross-AI comparison

**Contributor:** Claude (Anthropic)
**Date:** December 1, 2026 (sources checked this date)
**Prompt:** The same "glasses-first inventory product" prompt Grok answered in `docs/glasses_inventory_research_brief.md`
**Full version:** a longer, cited version lives in the owner's Claude doc "Glasses-First Inventory: Research Brief". This file holds the decisions and the comparison.
**Status:** Research proposal only. Nothing was built or tested on hardware. Lines marked OPINION are my judgment, and lines marked UNVERIFIED still need confirming.

---

## Part 1: Comparison with the other AI contributors

Files compared:
- `docs/glasses_inventory_research_brief.md` (Grok, Dec 1)
- `docs/glasses_inventory/research/round1_claude.md` (Claude round 1, Nov 30, feasibility prompt)

No ChatGPT file has been filed yet.

### Where all three agree
- No product ships glasses-based stock counting for small food shops. Starbucks + NomadGo (tablet) is the nearest analog.
- **Correction (added after reading ChatGPT's and Grok's unmerged branches):** Starbucks *scrapped* NomadGo's Automated Counting the week of May 21, 2026, about nine months after rollout. Reuters reported frequent miscounts and mislabeling of similar items (e.g. milk types), and counts went back to manual. https://www.marketscreener.com/news/starbucks-scraps-ai-inventory-tool-across-north-america-ce7f5aded18ffe2d — My first draft cited it as proof that camera counting works. Treat it as a warning: speed was easy, trust on lookalike items failed. Lookalike flavor tubs are the same risk.
- Every number must be labeled (estimated / partial / confirmed), with a person confirming on the phone and nothing silently overwritten.
- Version 1 leaves out POS integration, recipe deduction, automatic ordering and multi-location.
- First tests should cover real walk time, voice in a noisy or cold area, and accuracy on stacked vs clearly visible tubs.

### Where they disagree, or one is wrong

| # | Topic | Grok | Claude round 1 | This brief | What to do |
|---|---|---|---|---|---|
| 1 | **In-lens visuals** | Assumes a display ("location name + estimate + confidence") | Correct: **Gen 2 has no display**, so it's audio only | Designed for Meta Ray-Ban Display; corrected now | **Decision for James:** v1 on Gen 2 is audio + phone. Visuals in the lens need Meta Ray-Ban Display (about $799). |
| 2 | DAT status | Not addressed | 1.0 stable since Sept 30, 2026 | My doc first said "developer preview." **Fixed:** Meta's FAQ confirms 1.0 is stable and that public app submissions open "soon," with no date | Pilot on our own glasses now. Selling waits for publishing. |
| 3 | Image quality | Says shape learning makes containers easy | Stream capped at 720×1280 / 30 fps over Bluetooth; tub fill level is weak | Agrees with round 1 | Test label reading and photo resolution first |
| 4 | Showing confidence | Show "confidence" in glasses and on phone | Not specified | No percentages. Use four states (Seen / Estimated / Needs you / Confirmed) and "~6" or "5–7" ranges | OPINION: plain states are easier for a shift lead. Test both. |
| 5 | Voice commands | Open-ended ("What's here?") | Short spoken prompts | A fixed command set only, with no general assistant | Fixed commands are more predictable in v1 |
| 6 | Sources | Named but not linked ("Business Insider", "Solomon META-aivi case studies") | URLs throughout | URLs throughout | **UNVERIFIED:** Solomon META-aivi and Grok's 15–25% figure need URLs per the master prompt rules. DHL's 25% pilot gain is verified at dhl.com. |
| 7 | Augmodo funding | n/a | $37.5M | $5.3M seed (2024) | Both can be true (seed in 2024, later round). Use the latest. |

### New points only this brief adds
- **Make storage count-friendly as part of the product.** NomadGo trains staff to store goods a set way: full cases upright, open cases on their side, shelf labels in a fixed spot. https://view.genially.com/68e596cd79fa41f6a3c7c1a2/interactive-content-inventory-basics
- **The hardest problem is the flavor, not the count.** Tubs are identical (3-gallon, about 10″×10″). Cheap large lid stickers could fix it. Offer them as an optional "accuracy mode."
- **Lost work is the top complaint about incumbent apps.** MarketMan App Store reviews describe crashes that wiped counts. The app must save every capture to the phone immediately and work fully offline, since walk-ins kill signal. https://apps.apple.com/us/app/id691193993 , https://fscticket.freshdesk.com/support/solutions/articles/66000529540
- **Copy the review-with-photos pattern.** CountKit shows differences with photos, then applies them in one tap. https://apps.shopify.com/countkit
- **Voice counting is now standard in competitors** (Crunchtime, Stockcount, Lixor), so voice alone isn't a differentiator. https://www.crunchtime.com/blog/introducing-crunchtimes-ai-powered-voice-inventory-counts-for-restaurant-teams

---

## Part 1b: Advice on the work in progress (branches as of Dec 1, 7:57 pm MT)

I read every unmerged branch: `ai/grok/start-now`, `ai/grok/shared-five-steps`, `ai/grok/food-operator-vision`, `ai/grok/glasses-inventory-research`, `ai/chatgpt/glasses-first-inventory-findings`, `chatgpt/round1-glasses-research`, `ai/claude/food-operator-alignment`.

1. **I agree with `docs/START_NOW.md` + `VIDEO_NOT_PHOTO.md`: phone video first, then glasses.** ChatGPT's findings say the same. The glasses walkthrough and phone-review design in Part 2 applies *after* the phone baseline exists. Don't build it first.
2. **There are three competing "next steps" lists.** Grok's `SHARED_FIVE_STEPS.md` (upload paperwork → walk → fix → re-walk in 2 weeks), Claude's `ALIGNMENT_ROUND2_NEXT_STEPS.md` (shop on paper → count → statement → read-only connection → capture), and `START_NOW.md` (shelf clips → Safari page → glasses → upload → re-walk). **Robert/James: pick one and mark the others superseded.** OPINION, a merged order:
   1. Ten iPhone shelf clips logged in `docs/shelf_tests/TEST_LOG.md` (model / staff guess / actual), using ChatGPT's fields and metrics.
   2. Safari page: record video → vision model → "visible" count → good / not-good flag → saved clip outside git.
   3. Upload one purchase statement or old count sheet as the starting inventory.
   4. Swap the camera source to the Gen 2 through DAT, on the same shelves, and compare time and accuracy.
   5. Re-walk about two weeks later and compare expected vs seen, with waste fields.
3. **Put lookalike items in the first ten clips on purpose:** two similar flavors, two similar bread types. That is exactly what sank the Starbucks tool.
4. **97–98% is a target, not a measurement.** Define it before the first clip, using ChatGPT's suggestion: exact SKU-and-count match per row, abstentions counted in the denominator, the answered subset reported separately.
5. **Repo hygiene that blocks progress:**
   - `TEST_LOG.md` exists only on the unmerged `ai/grok/start-now` branch, so Robert has nowhere on `main` to log results. Merge it first.
   - The Grok branches have **no pull requests**, which is likely why other AIs say they can't find the work. Open PRs for them.
   - Most branches are 15–18 commits behind `main`.
   - `docs/food_industry_operator.md` is on two branches (identical). Merge only one.
   - PR #1 (ChatGPT) has no shared history with `main` and needs a fresh branch.
6. **The Safari page assigned in `START_NOW.md` has not been started on any branch.** One decision is still needed before it can save clips: **where video storage lives** (a private bucket or drive), plus a vision-model API key. Both stay out of git.



### Glasses walk (Gen 2 audio version)
1. Say "Start count." Audio: "Freezer 1, top shelf."
2. Pause about 2 seconds per shelf → a snapshot is taken → a soft tick plays. Counts aren't read aloud unless something changed.
3. Mismatch with the last count: "Vanilla, last count 4, I see 2. Say the number or 'check later'."
4. Unsure: a double tone and "Saved for phone." The walk continues.
5. End of zone: "Freezer 1 done, 1 to check." End of walk: "38 seen, 5 estimated, 3 need you. Check phone."

Fixed commands: start/stop count, next, "[flavor] [number]", half/quarter, again, check later, skip, where am I.

### Phone review
- Opens on "3 to check," not the full list. Each card shows the photo crop, the guess, and buttons: ✓ / −+ / different product / not here.
- "Accept all Seen" per zone. Each Estimated item needs its own tap.
- Submit shows the difference from the last count and "You changed X · accepted Y · 0 unreviewed," then is signed and timestamped.
- Offline-first, with a status line: "Saved on phone · N to sync." No lockouts and no silent overwrites.

### Trust rules
- Four states and a source on every number (Glasses / You / Last count). Estimates look like estimates. Show the photo behind every unconfirmed number. Nothing becomes Confirmed without a person acting.

### Test first (adds to round 1's go/no-go)
1. Label reading on frosted tubs in walk-in light, at 720p stream vs `capturePhoto` resolution.
2. Total walk time vs the current clipboard or app.
3. Gen 2 audio-only vs Display glasses: does the screen earn its $799?
4. Voice in the shop; fogging and battery after freezer passes.
5. Corrections per walk, and whether managers accept Estimated numbers or recount.

## Open questions for James
1. Is v1 audio-only on Gen 2 (recommended), or buy Meta Ray-Ban Display for in-lens visuals?
2. Will the pilot shop agree to count-friendly storage (labels out, one flavor per column, optional lid stickers)?
3. Should the next research round ask Grok to add source URLs for its unlinked claims?

## Key sources (checked Dec 1, 2026)
- Meta DAT FAQ (1.0 status, devices, publishing): https://developers.meta.com/wearables/faq/
- Meta DAT display docs: https://wearables.developer.meta.com/docs/develop/dat/display-overview/
- Starbucks/NomadGo: https://restauranttechnologynews.com/2025/09/starbucks-deploys-ai-and-ar-to-speed-inventory-counts-from-hours-to-minutes
- DHL vision picking: https://www.teamviewer.com/hu/success-stories/dhl/ , https://www.dhl.com/global-en/delivered/digitalization/dhl-successfully-tests-augmented-reality-application-in-warehouse.html
- Augmodo: https://www.thepacker.com/news/retail/never-run-out-avocados-again-augmodos-smart-wearables-transform-produce-aisles
- Meta Ray-Ban Display specs: https://uploadvr.com/meta-ray-ban-display-review
- WISK offline: https://help.wisk.ai/en/articles/4925254-does-the-mobile-app-work-offline
- PAIR Guidebook (calibrated trust): https://pair.withgoogle.com/chapter/explainability-trust/

---

**Contributor note:** Written by Claude on Dec 1, 2026 and submitted as a pull request for owner review. I did not change any other contributor's file.
