# Omni1 wrap — December 7, 2026

**Status:** omni1 for grok is wrapped on branch `ai/grok/omni1-final`. This is the index for the next session. The older handoffs below are kept.

- Done and consolidated: Track 9 (website and Ember), partial Tracks 2 and 7 (pricing), Track 3 pricing matrix (81 competitors).
- Portrait: decided. James merged pull request #52. Homepage, chat launcher, and chat header use `website/ember-3d.jpg`. `ember.svg` remains.
- Pricing menu, not yet approved to say to a customer: Shop $149 per location per month ($249 open), setup $500; Operator $299, setup $500 for a small shop; Facility $1,500 or $3,500, setup waived or $40 an hour capped at $1,000. Glasses included. D-SETUP-1 and D-PRICE-5 are decided. D-PRICE-SHOP ($149 vs $249) is open.
- Pull request #54 was merged to main before this wrap. Pull requests #53 and #55 stay open. This branch supersedes them. Do not close them from this work.
- **Next round: Track 1, food-service operations. Not started.** Tracks 4, 5, 6, 8, and 10 are not started. Tracks 2 and 7 are partial.

# Session handoff — omni1 Track 9

**Purpose:** Let the next session start from this folder instead of rereading the whole repository.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high that Track 9 is filed and that tracks 1–8 and 10 were not started. The portrait decision is still open.
**Related documents:** `00_README.md`, `09_website_teardown_and_spec.md`, `DECISIONS_FOR_HUMANS.md`, `SOURCES.md`, `WEBSITE_CHANGE_NOTES.md`, `PRICING_RECOMMENDATION.md`, `pricing_model.csv`

## Read this first — three tiers and Ziegenfelder, December 7, 2026

Robbie decided the same day that glasses are not priced. No per-pair fee. The $10 cap is a superseded note. Tier prices are unchanged. He also named The Ziegenfelder Company. Public pages support Wheeling, West Virginia, plus plants named in California and Colorado. The offer is now one menu in `PRICING_3_TIER_SYSTEM.md`: Shop $149 per location, Operator $299 per location, Facility $1,500 or $3,500 per facility. The earlier recommendation file is kept and marked superseded for the offer. Ember's home is `EMBER_WHERE_SHE_LIVES.md`. Do not say a Facility price to Ziegenfelder until D-TIER-1 and D-TIER-2 are accepted. No one was contacted.

## Read this first — pricing session, December 7, 2026

A second omni1 session, on branch `ai/grok/omni1-pricing`, made from `main`. It does not change pull request #53.

- Contributor: grok. Focus: pricing-relevant parts of tracks 2 and 7. Partial on purpose.
- Recommendation: Shop Rate $149 per location per month, Operator Rate $299, month to month, no savings share. Pilot $0 for eight weeks. Opinion. See `PRICING_RECOMMENDATION.md`.
- Files this session: `02_market_and_money.md`, `07_business_model_and_gtm.md`, `PRICING_RECOMMENDATION.md`, `pricing_model.csv`, plus additions to this file, `SOURCES.md`, and `DECISIONS_FOR_HUMANS.md`.
- Track 9 files (`00_README.md`, `09_website_teardown_and_spec.md`, and the website edits) stay on `ai/grok/omni1-research`. They were not copied onto this branch. The Track 9 handoff below is the copied record of that session.
- Tracks 1, 3, 4, 5, 6, 8, and 10 are still not started. Track 2 and Track 7 are partial, not closed.
- Next session: if James and Robbie accept D-PRICE-1, the human action is to run the eight-week pilot and log hours. The next research track is still Track 1 (how a shop actually counts), because the price is sensitive to hours we have not timed. Do not put the draft price on the website until they accept it.
- NOT FOUND, still: pilot sales, a primary willingness-to-pay survey, xtraCHEF's dollar price, a national restaurant location table opened this session.

## Status (Track 9 session, copied)

## Status

- Date: December 7, 2026
- Contributor: grok
- FOCUS: 9
- Branch: `ai/grok/omni1-research`
- Pull request: open against `main` after this session pushes. Title: `[grok] omni1 research: Track 9 website and Ember`. Not merged. This session does not merge it.
- PR #52 (`ai/grok/ember-hyperrealistic-3d`, `website/ember-3d.jpg`): still open, unmerged, not approved. This branch does not depend on it and does not copy the JPEG.

## Plan that was followed

Written here as the plan this session executed. Orientation was read before the teardowns. The plan file was not committed before the fetches; the list below is the list that was actually used.

Sites, deep first: Linear, Vercel, Stripe, Anthropic plus Claude, Toast (home and pricing), MarginEdge (home and pricing), Nory, MarketMan. Then shorter: 7shifts (home and pricing), Owner.com, Square restaurants, Intercom, Notion, Restaurant365, Supy.

Our site: in-repo `website/` and the live Pages URL on the same day. PR #52: pull request object, file hash, dimensions, and a look at the JPEG without copying it onto this branch.

## Tracks

- Done: 9 (teardowns, current-site review, portrait recommendation, audiences, spec, and a first additive website pass).
- In progress: none.
- Not started: 1, 2, 3, 4, 5, 6, 7, 8, 10.

# Progress — omni1, Grok

**Title:** Session handoff for Track 3  
**Purpose:** So the next session does not redo this track or invent the missing rows.  
**Status:** research  
**Contributor:** Grok  
**Date:** 2026-12-07  
**FOCUS:** Track 3 only, pricing-weighted  
**Branch:** `ai/grok/omni1-competitors`  
**Confidence summary:** Track 3 is filed. It is not a full ten-track run.  
**Related documents:** `03_competitive_teardown.md`, `competitors.csv`, `SOURCES_competitors.md`

## Tracks

| Track | State |
|---|---|
| 1 Food-service operations | Not started |
| 2 Market size and money | Not started |
| 3 Competitive teardown | Filed this session. Pricing is the depth. Feature love/hate reviews and funding were not given equal depth. |
| 4 Capture hardware | Not started |
| 5 AI roadmap | Not started |
| 6 Integrations | Not started |
| 7 Business model and GTM | Not started. Tier prices here are an input to that track, not a substitute. |
| 8 Legal and privacy | Not started |
| 9 Website | Not started |
| 10 Vision | Not started |
| Phase 6 consolidation | Not started. No other contributor's omni1 folder was present to consolidate. |

## Files written this session

- `docs/research/omni1/grok/00_README.md`
- `docs/research/omni1/grok/00_REPO_ORIENTATION.md`
- `docs/research/omni1/grok/09_website_teardown_and_spec.md`
- `docs/research/omni1/grok/SOURCES.md`
- `docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md`
- `docs/research/omni1/grok/WEBSITE_CHANGE_NOTES.md`
- `docs/research/omni1/grok/PROGRESS.md` (this file)
- Dated addenda on `docs/PROJECT_INDEX.md` and `docs/OPEN_QUESTIONS_AND_DECISIONS.md`
- Additive edits in `website/index.html`, `website/script.js`, `website/styles.css`, `website/ember-chat.css`, `website/privacy.html`

## Open leads

- Field Core Web Vitals for `https://thecollectivemind364.github.io/Vision-Eyesight/` after this branch is merged. Not measured this session. Thresholds are in the track file (LCP 2.5s, INP 200ms, CLS 0.1, 75th percentile).
- A screen-reader pass and a written accessibility statement. Human work.
- Nory's real contract price. Homepage has no price list. Secondary blogs cite a calculator figure of £299. Not verified against a Nory page that states a price.
- Rob versus Ron Gentry on MarginEdge's own pages. Not resolved.
- Apicbase marketing site. `https://www.apicbase.com/` returned a login wall. Not used as a teardown.

## NOT FOUND

- The required homepage sentence on the live site or on `main` before this branch. It is in `docs/collective_si_website_plan.md` only, until this branch.
- A written approval of `ember-3d.jpg`.
- Publicity consent for naming the pilot shop.
- A custom domain decision.
- Our own price, customer count, or measured count time.
- PageSpeed / CrUX numbers for our URL.
- A primary source that picks between the two Gentry spellings.

## Unresolved questions

See `DECISIONS_FOR_HUMANS.md`. The blocking one is D-WEB-1: James Robert Berry and Robbie both have to sign off before any Ember portrait replaces `ember.svg`. PR #52 stays a separate proposal.

Spillover, not started:

- Track 4: whether glasses can "ding" only on exceptions. Do not put that on the website.
- Track 7: what the operator service costs. Do not invent a price from MarginEdge's $350 or MarketMan's $249.

## Exact next steps

Track 9's questions are answered. The next omni1 session should not redo this folder.

Recommended next track: **Track 1, food-service operations**, because the website now promises a count a person can sign, and the pilot shop's actual count, waste, and invoice path is the evidence that page is not allowed to invent. If James and Robbie would rather unblock the portrait first, that is a decision on D-WEB-1, not a new research track. Do not merge PR #52 as a substitute for that decision.

Whoever continues should read this file, `DECISIONS_FOR_HUMANS.md`, and the top of `09_website_teardown_and_spec.md` before opening another track.

- `docs/research/omni1/grok/03_competitive_teardown.md`
- `docs/research/omni1/grok/competitors.csv` (81 rows)
- `docs/research/omni1/grok/SOURCES.md`
- `docs/research/omni1/grok/SOURCES_competitors.md`
- `docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md`
- `docs/research/omni1/grok/PROGRESS.md`
- Dated addenda on `docs/PROJECT_INDEX.md` and `docs/OPEN_QUESTIONS_AND_DECISIONS.md`. No existing paragraph was rewritten.

## Counts

- 81 companies in the matrix.
- 32 with a vendor-published dollar labeled VERIFIED.
- 20 labeled NOT FOUND for a price.
- The rest are estimates, including food-ERP ranges that conflict and were not averaged.
- 100 was the ask. 81 is the honest sourced count. See the teardown for names that were not given a row.

## NOT FOUND (do not backfill from memory)

Public rate cards, this session, for: BILL, Melio, Ramp, Tipalti, Xero, Vuzix, RealWear, TeamViewer Frontline, Scandit, Afresh, Gather AI, Manhattan, Blue Yonder, Körber, Epicor, Plex, QAD, Fourth, Harri, Choco, Pepper, Notch. A Meta Ray-Ban inventory product with a price. The Utah shop's current software bill. A primary post-mortem with a contract value for Grabango. A safe single number for Aptean, Deacom, BatchMaster, Sage X3, Infor, or NetSuite.

## Next session

Do not rebuild the matrix unless a vendor page has changed. If pricing is extended, add rows to the CSV and a dated note in the teardown. Do not delete rows.

Best next track is **Track 7** (offer design) using the three proposed prices as options, or **Track 2** (what a shop already spends) because that is the fact that moves Tier 1. Track 4 is still required before any glasses claim on a pricing page.

First question next time: what the pilot shop pays today for POS and accounting.
