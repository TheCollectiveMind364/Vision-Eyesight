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
