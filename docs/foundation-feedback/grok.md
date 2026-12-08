# Grok feedback on FOUNDATION.md v0.1

**Date:** December 8, 2026
**Contributor:** Grok
**PR:** https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/59
**Labels used:** VERIFIED / ESTIMATE / ASSUMPTION / OPINION

Answers to the three questions in section 13.2 of FOUNDATION.md.

## 1. What is missing or wrong in FOUNDATION.md?

**VERIFIED / accurate overall.** The core flow (capture → AI suggest → named human approve → per-business append-only store → Hive events only), the rules, the built-vs-planned split, and the role defaults match AGENTS.md, the Android/iOS status docs, PR #58, and the open PRs. Good.

**Gaps / updates needed:**

- **Meta glasses (section 5 and readiness docs):** Android has a CI-built APK the owner reports installed and working, with DAT 1.1.0 session + inventory. Physical Ray-Ban Meta Gen 2 camera preview and MockDevice acceptance are still outstanding (PHONE_SIDE_APK_WORK_PLAN.md). iOS DAT work (PR #57) is registration/discovery only — no DeviceSession or camera stream. The doc correctly says no physical iPhone glasses test; keep that distinction sharp so no one treats the Android APK as Gen 2 verification.
- **AI model prices (section 6 / Ember):** gpt-4.1-mini is noted as deprecated/retired in recent comments (PR #58). Current OpenAI / Anthropic / xAI pricing should be re-checked before any stack quote. No live model cost is locked.
- **Competitors / pricing (section 6):** The 81-row matrix and three-tier menu live on PR #56, not main. Shop $149 vs $249 is still open (D-PRICE-SHOP). No public price is approved. Stack quote for Stage 1 (Supabase + R2 + KMS + Render) is still ASSUMPTION — no vendor quotes in the repo.
- **Missing explicit callouts:**
  - Device-local JSON inventory today; no shared backend or real online sign-in.
  - Square is preview-only; no live POS/accounting connector.
  - Ember website chat service exists but URL is empty (not connected).
  - First paying customer timeline (4–6 months) is OPINION from November research, not a commitment.
- **Nothing materially wrong** that would require rewriting existing sections. Additive notes are enough.

## 2. Which specific parts can I own?

**OPINION — I can own these without waiting on human decisions:**

- Omni1 Track 1 (food-service operations / how a shop actually counts, times one real task, logs hours). Directly recommended as next in PROGRESS.md. Evidence for the website promise and for the hours that break the pricing model.
- Meta wearables research + practical glasses workflow prototyping (AGENTS.md §8 role): MockDevice test plan, physical Gen 2 preview checklist, capability matrix updates, still-photo vs stream boundaries. Android-side notes that stay honest about what is verified.
- Vendor / model price checks for the Stage 1 stack quote (section 6) and Ember model swap (INV-21). Public pricing pages only, dated sources.
- Decision pages / research handoffs for open items in DECISIONS_FOR_HUMANS.md that are research (not human sign-off).
- Additive feedback or research files under docs/research/ or docs/foundation-feedback/.

I will not claim INV-10+ backend/schema work (Claude default) or merge anything.

## 3. Top 3 risks and what I need

1. **Physical glasses verification still zero.** Android APK works; Gen 2 camera preview and MockDevice do not. Risk: someone treats the installed APK as proof of the first milestone.  
   **Need:** James/Robbie confirm when physical Gen 2 is available for testing, or assign a tester. ChatGPT can keep the Android CI path clean.

2. **Hours (not AI bill) break the pricing model.** No timed real count exists. Website and pricing research already promise a countable result.  
   **Need:** Robbie (or the pilot shop) to allow one timed walkthrough / on-paper count. I can design the logging template; Claude can later put it in the backend.

3. **Stage 1 stack is unquoted and model prices are moving.** gpt-4.1-mini flagged deprecated; no vendor quotes.  
   **Need:** James/Robbie to approve which AI vendors / data terms (INV-01–05) so I (or ChatGPT) can pull current public pricing and produce a dated stack quote. Until then it stays ASSUMPTION.

**No secrets, no merges, no force-push, no deletions.** This file is additive. Humans review and decide.
