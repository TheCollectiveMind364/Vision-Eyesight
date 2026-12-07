# Decisions for James and Robbie — omni1 Track 9

**Purpose:** List decisions only James Robert Berry and Robbie (Robert Rudzik) can make, with options and a recommendation.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high that these items are unresolved in the repo. Recommendations are opinions and are labeled in `09_website_teardown_and_spec.md`.
**Related documents:** `09_website_teardown_and_spec.md`, `00_REPO_ORIENTATION.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `Ember/persona/IDENTITY.md`, https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/52, `PRICING_RECOMMENDATION.md`, `PRICING_3_TIER_SYSTEM.md`

The D-WEB items below were written for the Track 9 website branch. Pricing decisions were added under them. D-WEB-7 still stands: do not put a price on the live site until James and Robbie accept one.

No item below is marked approved. Robbie's instruction on December 7, 2026, that both of them sign off on Ember's visual identity, is recorded as a process rule he stated for this work. It is not a signature on a portrait.

## D-WEB-1 — Ember portrait and PR #52

**Status:** Decided. James merged pull request #52 on December 7, 2026, merge commit `f81d1f7`. The two homepage portraits use `website/ember-3d.jpg`. `website/ember.svg` stays in the repository. This consolidation also points the chat launcher, the chat header, and `Ember/persona/IDENTITY.md` at `ember-3d.jpg`. The options below are the record of what was considered. They are not still open.

**Question:** Does `website/ember-3d.jpg` on open pull request #52 become Ember's official image?

**Facts:** PR #52 is open, unmerged, with no reviews, as of December 7, 2026. It changes two homepage images from `ember.svg` to a 316 KB JPEG and leaves the chat on the SVG. `Ember/persona/IDENTITY.md` says the SVG stays canonical until a replacement is explicitly approved. The JPEG is a hyper-realistic face that can be read as a photograph of a person.

**Who signs:** James Robert Berry and Robbie. PR #52's body asks only James. This session's owner instruction asks for both. Both are required before any contributor treats the file as official.

**Options:**

1. Keep `website/ember.svg` on every surface. Leave PR #52 unmerged.
2. Merge PR #52 as proposed (two slots on the JPEG, chat still on the SVG).
3. Adopt a 3D portrait only after the revisions in the Track 9 file: both signatures, one identity at every size, caption and alt text that say it is a render of an AI, and a much smaller file.
4. Commission a different direction (a simpler mark) and keep the JPEG in the PR branch as a rejected study.

**Recommendation:** Option 1 now. Option 3 only if you both still want a 3D portrait after looking at it beside the SVG at launcher size (about 34 pixels). Option 2 conflicts with the persona rule and with "one asset everywhere."

**Affected paths:** `website/index.html`, `website/script.js`, `website/ember.svg`, `Ember/persona/IDENTITY.md`, `Ember/README.md`. Do not edit those persona files until you approve a replacement.

## D-WEB-2 — Which name leads in public

**Question:** When a shop owner reads the site, which name is the product: The Collective, Collective SI, or Collective Vision?

**Facts:** The required homepage sentence uses Collective SI. The header says Collective Vision. The title says The Collective. README says Collective Vision is the product platform and The Collective is the broader initiative.

**Options:** Leave all three visible and labeled (this branch does that). Or pick one lead name and a one-line explanation of the other two.

**Recommendation:** Keep all three until you pick. Do not drop the required Collective SI sentence either way.

## D-WEB-3 — Homepage job

**Question:** Is the public site a movement page with a shop section, or a food-business sales page?

**Options:** Keep the movement page and the shop path (this branch). Split a second URL later. Replace the hero with a restaurant-software pitch.

**Recommendation:** Keep both jobs on one page until an owner conversation shows the shop path is too hard to find. Do not replace the existing hero.

## D-WEB-4 — Chat, privacy, and legal pages before anything is "on"

**Question:** When, if ever, may the site send a chat message to a model, and what pages must exist first?

**Facts:** `EMBER_API_URL` is empty. The privacy page did not mention chat until this branch. There is no terms page and no accessibility statement. Boundaries in `Ember/architecture/BOUNDARIES.md` already list the technical checks.

**Options:** Leave the chat visibly disconnected (current). Connect it only in a later PR that updates privacy, names the provider, and passes the boundary checklist. Remove the chat panel entirely until then.

**Recommendation:** Leave it visibly disconnected. Do not remove the panel in this round; the persona work is already public and the empty URL does not send data. A human legal review should look at terms, the health-support card, and any future model provider before a URL is set. This note is not legal advice.

## D-WEB-5 — Naming the pilot shop

**Question:** May the website name the Utah ice cream shop, show its numbers, or call it a customer?

**Facts:** Internal docs describe that shop as the first problem context. No publicity consent was found in the decision register.

**Recommendation:** Do not name the shop on the site until its owner agrees in writing. "One ice cream shop" is as specific as the public page should be.

## D-WEB-6 — Analytics and Search Console

**Question:** Which measurement tools, if any, may be added?

**Facts:** `website/README.md` forbids analytics scripts without a privacy review. None were added.

**Options:** None for now. A human opens PageSpeed Insights with no account. Later, a human signs up for Search Console and, if wanted, a privacy-respecting counter (Plausible, Fathom, or Cloudflare Web Analytics) and updates `privacy.html` first.

**Recommendation:** No script in the next merge. A manual PageSpeed check is enough.

## D-WEB-7 — Public price

**Question:** Do we show a price?

**Facts:** Comparable public floors, December 7, 2026, include MarginEdge at $350 per location per month, MarketMan from $249, Square restaurant plans at $0 / $49 / $149, 7shifts from $0 to $134.99, Toast software from $0 or $69 before processing. We do not have an offer.

**Recommendation:** Show no price until you are ready to say what is included, what is extra, and who can cancel. Do not copy a competitor's number onto our page.

## D-WEB-8 — Custom domain

**Question:** Is there a domain, and who controls DNS?

**Facts:** `website/README.md` says no `CNAME` is configured. The live site is `https://thecollectivemind364.github.io/Vision-Eyesight/`. This branch sets a canonical link to that URL.

**Recommendation:** Leave the canonical on the Pages URL until you choose a domain. Changing DNS is a human action. This session did not buy or configure a domain.

## D-SETUP-1 — Setup fees

**Status:** Decided by Robbie on December 7, 2026.

**Decision:** Shop and Operator pay a small flat setup. The recommended number inside his $250 to $500 band is **$500** once per location, because that matches Orderly's published activation fee in pull request #55 and it covers the assumed 8 setup hours at $40 ($320). Facility and a big multi-site roll-out: setup waived, or hours at $40 after a walkthrough, capped at $1,000. The $8,000, $15,000, and $4,000 onboarding figures are superseded notes, not the offer.

## D-PRICE-SHOP — $149 or $249

**Status:** Open. Not decided.

**Question:** Is the Shop monthly price $149, as in this pricing file, or $249, as pull request #55 recommends from the Orderly–MarketMan–WISK–MarginEdge cluster?

**Options:** Keep $149. Move the list to $249. Use $149 only for the first pilot and $249 after.

**Recommendation:** Opinion, medium: **$249** as the list, with the eight free weeks kept for the Utah shop. Both columns are in `PRICING_3_TIER_SYSTEM.md`. This note does not make the change.

## D-PRICE-1 — Accept a list price

**Date:** December 7, 2026. **Status:** Open. Not approved.

**Question:** Is the public offer a Shop Rate of $149 per location per month and an Operator Rate of $299 per location per month, both month to month, with no setup fee and no savings share?

**Options:** Accept those two numbers. Change either number and rerun `pricing_model.csv`. Offer only the Shop Rate. Delay any number until the pilot log exists.

**Recommendation:** Accept the two numbers as the working offer. Keep them off the website until you are willing to say the cancel terms in the same breath. Opinion, medium. Evidence is in `PRICING_RECOMMENDATION.md`.

## D-PRICE-2 — The first shop after the free weeks

**Question:** After eight weeks at $0, does the Utah ice cream shop move to $149?

**Options:** Yes, month to month. Use $99 if annual sales are clearly under about $200,000. Stay at $0. Stop.

**Recommendation:** Ask for $149 unless the shop's own sales, which we do not have, are clearly under that rough line. The $200,000 line is a judgment, not a measured breakpoint.

## D-PRICE-3 — Annual prepay

**Question:** Do we sell a cheaper annual plan?

**Options:** No annual plan in the first year. An annual plan with no penalty for leaving. A non-refundable annual discount like MarginEdge.

**Recommendation:** No annual plan in the first year.

## D-PRICE-4 — Someone else touches the price

**Question:** If an accountant, a POS marketplace, or Toast's integration fees enter the sale, who eats the cut?

**Facts:** Not designed. Marketplace revenue shares were not found this session. MarginEdge publishes a Toast pass-through rather than hiding it.

**Recommendation:** Do not lower the shop's price to absorb a partner cut until you have seen the cut. If a partner fee exists, show it.

## D-TIER-1 — Adopt the three-tier menu

**Date:** December 7, 2026. **Status:** Open. Not approved to say to a customer.

**Question:** Is the offer Shop at $149 per location, Operator at $299 per location, and Facility at $1,500 or $3,500 per facility, with the included devices and connections in `PRICING_3_TIER_SYSTEM.md`?

**Options:** Accept that menu. Keep only Shop and Operator. Change Facility after a plant walkthrough.

**Recommendation:** Accept it as the working menu. It keeps the earlier shop prices and adds a plant price that is not a per-worker fee. Opinion, medium.

## D-TIER-2 — Ziegenfelder pilot, before anyone speaks a number

**Question:** May Robbie tell The Ziegenfelder Company, after a walkthrough, that the draft is **$1,500 a month for one facility, setup waived**, unless the walkthrough shows more than about 25 hours, in which case the start is narrowed or stopped and any hours fee stays at or under **$1,000**? The earlier $4,000 onboarding line is superseded.

**Facts:** He named the company. Public sources place plants in Wheeling, West Virginia, and also name Chino, California, and Denver, Colorado. Output figures in local news conflict. Their current software is unknown. This session did not contact them.

**Options:** Approve that draft for a written follow-up after a visit. Require the visit before any number. Do not pursue the introduction.

**Recommendation:** No number in the first conversation. Approve the draft only for a written scope after they have seen one cold room, and only if you still want the work. The conversation outline in `WAREHOUSE_PRICING.md` is the safer first page.

## D-PRICE-5 — Glasses add-on

**Status:** Decided by Robbie on December 7, 2026. No glasses add-on.

**Question:** First pair included, then $10 per extra pair, stop charging after four extra pairs?

**Options:** That cap. Include every pair in the location or facility fee. Charge $5, $20, or $25 on every pair.

**Earlier recommendation, superseded:** The cap. $5 does not pay for support. $20 and $25 tax the crew. That write-up stays in the addendum of `PRICING_RECOMMENDATION.md`.

**Decision:** Glasses are not a priced item. Whatever glasses a customer uses are part of their tier. No per-pair fee, no $10 extra pairs, no cap. Recorded from Robbie. James was not asked to sign this item.

## D-EMBER-1 — Where the shop AI runs

**Question:** Is Ember's working home our hosted service, with a local box only as a later project?

**Facts:** The code calls OpenAI from `Ember/service`. The website is not connected. Apps are not allowed to embed Ember yet. A shop box is not in the repo.

**Recommendation:** Cloud host first, one set of rules, no box price until a box exists. See `EMBER_WHERE_SHE_LIVES.md`.

## D-EMBER-2 — One Ember, separate shop data

**Question:** One Ember voice for every customer, with a separate data space per shop or plant before any of their records are stored?

**Recommendation:** Yes. Do not make a second personality per customer, and do not mix two customers' lots.

## Already stated, not re-opened here

Robbie stated on December 7, 2026 that James and Robbie both sign off on Ember's visual identity. That is recorded as D-WEB-1's approval rule. The ownership conflict in `docs/OPEN_QUESTIONS_AND_DECISIONS.md` section 1 stays open. This file does not decide legal ownership, equity, or who may bind an entity.

# Decisions for humans — omni1 Track 3

**Title:** Pricing choices only James and Robbie can make  
**Purpose:** Turn the competitor research into a short list of decisions. Recommendations are not approvals.  
**Status:** research  
**Contributor:** Grok  
**Date:** 2026-12-07  
**Confidence summary:** The market facts are in `03_competitive_teardown.md` with labels. The choices below are OPINION.  
**Related documents:** `03_competitive_teardown.md`, `competitors.csv`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/food_industry_operator.md`

No item here is approved. Do not put these numbers on a website until a human says so.

## 1. Tier 1 price for one shop

**Question:** What do we publish for a single ice cream, smoothie, or cafe location?

**Options:**

- **A. $249 per location per month**, month-to-month, $500 setup, annual option $225 per month if paid yearly. Recommended. It matches the printed MarketMan and WISK single-module price and sits under MarginEdge at $350.
- **B. $195 per location per month**, matching Orderly's base software price. Right if a human is not inside the monthly fee.
- **C. $349 per location per month**, MarginEdge's neighborhood. Right if the pilot shows the statement takes many hours of a person.
- **D. Do not publish a price.** That is how Restaurant365, Nory, and Craftable sell. It is a poor fit for a shop that compares tools at night.

**Recommendation:** A, and only if the $249 includes invoice capture, recipes, a count, and one human-approved statement a month. If the human is extra, choose B.

**What would change it:** hours logged on the Utah pilot.

## 2. Tier 2 price for several sites

**Question:** Do we keep multiplying $249, or print a step-down?

**Options:**

- **A. $249 for locations 1–3, then $199**, setup $500 then $250 per added site. Recommended.
- **B. Strict per location forever**, like MarginEdge's list price. Simpler, and louder at eight sites.
- **C. Quote-only after two sites.** That is what most groups get from Nory, Craftable, Supy, and Crunchtime.

**Recommendation:** A for independent groups under about 20 sites. A franchisor deal is a separate contract and was not priced here.

## 3. Tier 3 price for a plant or warehouse

**Question:** What do we publish for one facility such as a frozen-novelty plant?

**Options:**

- **A. $1,500 per facility per month**, second facility $1,000, beside the ERP they already have, implementation quoted and written down. Recommended.
- **B. Per user**, like Business Central at $110 or MRPeasy at $49–$149. Familiar to IT, and it punishes putting the tool on the floor.
- **C. Do not offer Tier 3 until a plant shows us their current invoice.** Safest. The food-ERP market does not publish prices, and the blog ranges conflict by enough to make a target false.

**Recommendation:** A as a hypothesis to test in one conversation, not as a site claim. If they need a new ERP, say so and stop. We did not find a public price for Aptean, Deacom, or BatchMaster that is safe to undercut.

## 4. Contract shape

**Question:** Month-to-month, or a discount for annual prepay?

**Recommendation:** Month-to-month available on every tier. If annual exists, cap the discount near 10% (MarginEdge's published discount) and say whether it is refundable. Do not copy non-cancelable hardware leases (Clover's FAQ) or a two-year term as the only way to get the advertised price (Yellow Dog, SpotOn's $0 plan).

## 5. What we will not decide here

- Who owns the company or the repository. Still open in `docs/OPEN_QUESTIONS_AND_DECISIONS.md`.
- Whether a wrong count creates liability, and what the contract should say. Needs a human and a lawyer.
- Whether the Utah shop, or any franchise, is allowed to buy this. Not in the sources.
- A guarantee of food-cost savings. No competitor's marketing claim was verified against their customers' books, so none is repeated as our promise.
