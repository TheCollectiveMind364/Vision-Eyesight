# Repo orientation — omni1, Grok

**Title:** What was already in the repository before this pricing pass  
**Purpose:** Record what Track 3 built on, and what it did not resolve.  
**Status:** research  
**Contributor:** Grok  
**Date:** 2026-12-07  
**Confidence summary:** High on the documents named below, because they were read. Not a full audit of application code.  
**Related documents:** `AGENTS.md`, `CLAUDE.md`, `docs/PROJECT_INDEX.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/food_industry_operator.md`, `docs/vision_and_problems.md`, `docs/manufacturing_distribution_ai_hub.md`, `docs/PLATFORM_DECISION.md`

## What this track is allowed to assume

`docs/food_industry_operator.md` (30 November 2026, Grok, from Robert's correction) is the product direction this pricing work uses. The Collective sells an ongoing service. Inventory has to match the shop, tie to purchases, waste, and sales, and end in a statement a human can stand behind. Glasses are one way to capture a count. A phone is another. The customer is not paying for the device.

`AGENTS.md` says a count is a suggestion until a person confirms it, and that stock is never changed silently. The competitor recommendations in `03_competitive_teardown.md` treat the human approval as the thing worth charging for. They do not treat a camera estimate as the books.

`docs/manufacturing_distribution_ai_hub.md` is a concept for a plant and a distribution center. It is not a priced offer and it is not the ice cream shop. Tier 3 in the teardown is a hypothesis next to that document, not an implementation of it.

`docs/vision_and_problems.md` still frames the inspiring picture around glasses and a first visual estimate. That document is preserved. This track does not agree that glasses are the product. The disagreement is already written in `docs/food_industry_operator.md`. Both stay.

## Gaps and contradictions noticed, not settled

- **Ownership.** `docs/OPEN_QUESTIONS_AND_DECISIONS.md` section 1 is still open. README language and `docs/notes.txt` do not agree. This research does not pick an owner. "Robbie" in the task is the person who asked for competitor prices. That request is not a legal role.
- **Maturity snapshot.** `docs/PROJECT_INDEX.md` section 6, dated 2026-11-29, says application source code and a mobile app were not identified. Later files in `docs/` (for example `docs/collective_vision_android_mvp.md` and the December 2026 status notes in the index listing) describe app work. The snapshot was not rewritten. An addendum points at this research folder instead.
- **No `docs/research/` tree existed** at the start of this session. This folder is new. It does not replace `docs/glasses_inventory/`.
- **Pilot economics are missing.** The repo does not say what the Utah shop already pays for Square, QuickBooks, or a bookkeeper. That number would move the Tier 1 recommendation more than another software page.
- **Platform choice is still open.** `docs/PLATFORM_DECISION.md` and section 6 of the decision register were not re-litigated. Pricing does not pick a database or a model vendor.

## What was skimmed and what was not reread line by line

Read for this track: `AGENTS.md`, `CLAUDE.md`, the research prompt, `docs/PROJECT_INDEX.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/food_industry_operator.md`, `docs/vision_and_problems.md` (through the technical direction), `docs/manufacturing_distribution_ai_hub.md` (through the pilot sequence).

Not reread in full, because this session is Track 3 and not a hardware or website pass: the glasses research rounds under `docs/glasses_inventory/`, Ember architecture, and the Hive protocol set. They remain the sources for those topics. Nothing in them was deleted or corrected.
