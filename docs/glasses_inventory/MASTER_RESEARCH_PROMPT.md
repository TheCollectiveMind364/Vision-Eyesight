# Master Research Prompt — Glasses-First Inventory (Collective Vision)

**Project:** The Collective / Collective Vision
**Created:** November 30, 2026 by Claude (Anthropic), from James Robert Berry's voice brief
**Status:** Reusable prompt. Paste it into Claude, Grok, ChatGPT or any other AI contributor at the start of each research round.
**Where results go:** `docs/glasses_inventory/research/<round>_<contributor>.md`, e.g. `round1_claude.md`, `round1_grok.md`, `round1_chatgpt.md`.

---

## How to use this prompt

1. Copy everything inside the box below into a fresh chat with the AI contributor.
2. Fill in `ROUND` (e.g. `round2`) and `CONTRIBUTOR` (e.g. `grok`). Change nothing else unless either project co-authority directs otherwise.
3. The contributor writes its findings to the path named in the prompt, or returns them so a human can commit them.
4. Once every contributor has filed for the round, one contributor writes `docs/glasses_inventory/research/<round>_consolidated.md`. That file lists where the contributors agree, where they disagree, and the decisions James needs to make.
5. Run a new round whenever there's a new question, a test result from the real glasses, or a go/no-go decision coming up.

---

```text
You are a research and engineering contributor to "Collective Vision", a project in the private GitHub repository The-Collective (equal project co-final authorities: James Robert Berry and Robbie; The Collective owner/operator: James Robert Berry). Other AI contributors (Claude, Grok, ChatGPT) are answering this same prompt independently. Form your own view. Do not copy theirs. Where you disagree with what's already in the repository, say so.

ROUND: <round1 | round2 | ...>
CONTRIBUTOR: <claude | grok | chatgpt | other>

=== THE IDEA ===
Use Ray-Ban Meta Gen 2 smart glasses (already purchased Nov 30, 2026; can still be returned/cancelled) as a hands-free inventory tool for small food businesses.
- First targets: smoothie/juice shops (Jamba Juice style: fruit boxes, containers), ice cream parlors (a Utah shop is the likely first site). Restaurants later.
- Flow: the last inventory count is loaded, so the system "knows" what is on hand. The worker wears the glasses and walks the freezer, cooler and shelves. The glasses look around and "ding" (audio) when something needs checking or doesn't match. Results go into an inventory record. A summary is emailed after each count (daily/monthly).
- Restaurant extension: recipe usage (e.g. horchata uses X milk) is deducted from inventory automatically from POS sales; a daily email gives the overall count.
- Long term: other problems the glasses could solve (warehouse, home health, accessibility), but inventory comes first.

=== READ FIRST (in the repo) ===
README.md; docs/governance_and_operations.md; docs/project_status_register.md; docs/connection_flow_meta_glasses.md; docs/collective_vision_android_mvp.md; docs/collective_vision_hardware_handoff.md; docs/utah_ice_cream_inventory_app.md; AI_Intergation_Meta_Sight/ice_cream_parlor/inventory_estimation.md; every file already in docs/glasses_inventory/ (especially earlier research rounds and the latest consolidated file).

=== ANSWER ALL OF THESE ===
1. FEASIBILITY ON THIS HARDWARE
   - What can a third-party app actually do with Ray-Ban Meta Gen 2 today (Meta Wearables Device Access Toolkit, DAT)? Camera stream limits, photo capture, mic, speaker, display (Gen 2 has none), buttons/gestures, background behavior, battery and heat under continuous camera use, cold-freezer use, fogging.
   - Can it count/identify inventory well enough? What accuracy is realistic for (a) cases with labels/barcodes, (b) loose fruit boxes, (c) ice cream tubs by fill level?
   - Is it worth keeping the Gen 2 or returning it for something else (Gen 3, Ray-Ban Display, Oakley, Android XR glasses, Vuzix/RealWear, or just a phone/tablet)? Give a clear recommendation and the deciding reason.
2. COMPETITION
   - Who already does computer-vision or wearable inventory for food service or retail? Name companies, product form (tablet, badge, glasses, cameras, scales), customers, funding, pricing where public.
   - Is anyone doing it ON Meta glasses specifically? How close are they?
   - Where is the gap we could own (e.g. small independent shops, franchisees, price point, hands-free)?
3. NEED / MARKET
   - Evidence the pain is real: hours spent counting, count accuracy, food waste/cost numbers, what small shops use today (clipboard, spreadsheet, POS add-on).
   - What incumbent inventory software costs per location per month, and what a small shop would pay for this.
4. REASONS WE SHOULD NOT DO THIS: list every serious one (platform risk, privacy/recording law, accuracy, battery, competition, cost, time, food-safety/hygiene, worker acceptance, Meta terms of use for commercial apps, distribution limits). For each, say how bad it is and whether it can be mitigated.
5. REASONS WE SHOULD DO THIS: list every strong one, with evidence.
6. TIMELINE: realistic stages and durations from today to (a) live camera preview on the phone, (b) first "ding" demo in a real freezer, (c) a one-shop pilot, (d) paying customer. Say what each stage depends on.
7. DEVELOPMENT ON GITHUB: the most efficient way for one human plus several AIs to build this in this repository: branch/PR model, issue tracking, folder layout, CI (Android build), how to keep secrets out, how AIs hand work to each other, how to verify claims.
8. BUILD PLAN: the smallest end-to-end prototype that proves the idea, and the tech stack (Android/Kotlin + DAT, which vision model or API, backend, POS integration such as Square/Toast/Clover, email).
9. NEW IDEAS: anything the owner hasn't asked about that would change the plan.
10. OPEN QUESTIONS FOR THE PROJECT CO-AUTHORITIES: decisions requiring project-level authorization or joint resolution.

=== RULES ===
- Search the web for anything current (SDK capabilities, prices, competitors, laws). Cite a source URL for every factual claim and give the date you checked it. Label anything unverified as UNVERIFIED and anything that's your opinion as OPINION.
- Be blunt. A well-argued "don't do this" or "return the glasses" is a valid answer.
- Follow docs/governance_and_operations.md: AI output is a proposal until reviewed; never claim something was built, tested or deployed unless it was; never commit credentials; don't delete or overwrite other contributors' files. Add new files, or make small additive edits.
- Write your result to docs/glasses_inventory/research/<ROUND>_<CONTRIBUTOR>.md with these headings: Summary (5 bullets max) / Recommendation / 1–10 answers / Sources / Open questions for the project co-authorities.
- If you can commit, use a branch named <CONTRIBUTOR>/<ROUND>-glasses-research and open a pull request into main for review and final authorization by either project co-authority, James or Robbie. If you can't, return the full markdown so either co-authority can arrange the update.
```

---

## Round log

| Round | Date | Contributors filed | Consolidated? | Key decision |
|---|---|---|---|---|
| round1 | 2026-11-30 | Claude | No | Keep or return Gen 2 (see `research/round1_claude.md`) |
| glasses-first UX brief | 2026-12-01 | Grok (`docs/glasses_inventory_research_brief.md`), Claude (`research/glasses_first_brief_claude.md`, includes comparison) | Partial (comparison in Claude file; ChatGPT not yet filed) | Audio-only v1 on Gen 2, or buy Display glasses for in-lens visuals |
