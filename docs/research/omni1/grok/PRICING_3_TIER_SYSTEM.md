# One price system, three tiers

**Purpose:** A single pricing system for a scoop shop, a multi-shop group, and a frozen-novelty plant such as The Ziegenfelder Company.
**Status:** research. Draft. Not a quote. Not approved to say to a customer.
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** the shop prices reuse the earlier verified competitive band and the cost model. The Facility price is an estimate. Ziegenfelder's public footprint is verified as far as the articles go; their software and volume are not.
**Related documents:** `PRICING_RECOMMENDATION.md`, `WAREHOUSE_PRICING.md`, `EMBER_WHERE_SHE_LIVES.md`, `pricing_model.csv`, `DECISIONS_FOR_HUMANS.md`

This file supersedes the offer in `PRICING_RECOMMENDATION.md`. That file stays. Its $149 and $299 rates are Tier Shop and Tier Operator here.

**Glasses, decided by Robbie on December 7, 2026.** There is no per-pair fee, no $10 extra-pair charge, and no cap. Glasses a customer uses are part of the tier. The earlier $5 / $10 / $20 / $25 analysis stays in the addendum of `PRICING_RECOMMENDATION.md` as a superseded note. It is not the offer.

Ember is included in every tier. She is the face. A human still signs the count. Where she runs is in `EMBER_WHERE_SHE_LIVES.md`. There is no per-person AI seat.

## The three tiers

Month to month after any onboarding project. No annual lock-in. No per-worker price. No discount for cutting staff. The bill scales on locations, facilities, or a volume step.

### Shop

**Who.** One independent food shop. The Utah ice cream pilot. A smoothie or juice shop next.

**Price.** **$149 per location per month** is the working number in this file. **$249** is an open alternative from pull request #55. Both are side by side below. A second shop is another location at the same monthly price.

**Setup.** **$500 once per location.** Robbie set the band at about $250 to $500 on December 7, 2026. The earlier "no setup fee" line is superseded. Math is in the setup section below.

**Included.** One selling location. The phone. Whatever glasses that shop uses. One connection to a system they already use. A suggested count. A monthly statement. A person on our side reviews it before it is called final. Planning load: about 1.5 hours of our time a month, which is the case that still contributes about $55 at one shop in `pricing_model.csv` before any extra glasses support.

**Not included.** We do not draft the full close unless they move to Operator. We do not place orders. We do not sell glasses and we do not bill for them. A second system connection is $20 a month. Ember is not extra.

**People-first.** The crew can all wear glasses without a new line on the bill. The bill does not fall if they send someone home.

**Pilot.** Unchanged from the earlier note: eight weeks at $0 for the first Utah ice cream shop, then Shop, unless sales are clearly under about $200,000 and James and Robbie choose $99 or a pause. That is D-PRICE-2.

### Operator

**Who.** A shop that wants us to draft the monthly close with them, or a small group of shops that wants that close at each site.

**Price.** **$299 per location per month.** Five shops are five times $299, not a seat license. If the work is a plant or a warehouse, they are on Facility, not five "locations" of Operator.

**Setup.** **$500 once per location** for a small shop on this tier, the same flat fee as Shop. A big multi-site roll-out uses the Facility rule instead: waived, or hours after a walkthrough, capped. The earlier "no setup fee" line is superseded.

**Included.** Everything in Shop, plus we draft beginning, purchases, waste, sold-or-used, and ending, and we write the gap if it does not balance. Glasses they use. Two system connections. Planning load: about 4 hours of our time a month per location. The earlier sheet shows that still contributes about $100 at one location, and it breaks near 6.5 hours.

**People-first.** The extra money pays for our hours, not for a smaller crew of theirs. A group is not pushed to fire a manager to "earn" a discount.

### Facility

**Who.** One cold plant, warehouse, or production building. The Ziegenfelder kind of operation: ingredients, work in process, finished cases, lots, pallets, and wholesale shipments. Not a scoop shop.

**Price.** **$1,500 per facility per month** while they are in the Start band. **$3,500 per facility per month** when they cross it.

**Setup.** Waived, or kept small. If we charge, it is **$40 an hour** after a walkthrough, **capped at $1,000**. Robbie's reason: the monthly fee already covers a large block of setup hours within a month or two, and a big check only adds friction. The earlier list of **$8,000** at Start and **$15,000** at Grow is superseded. It stays in `WAREHOUSE_PRICING.md` and in the CSV as the dated estimate, not as the offer.

**Start band, ASSUMPTION.** One cold building, up to about 500 active SKUs, up to about 1,000 shipments a month. **Grow** is a second building or clearly more lots and shipments. Above that, a written quote. We do not pretend to be Aptean.

**Included.** The building, not the headcount. Up to five phones or scanners they already own. Glasses they use. Two system connections. Cycle counts and a monthly inventory statement a person signs. Lot and FEFO as the way the count is kept. Human review on our side. Planning load at Start: about 12 hours a month, contribution about $845 on $1,500 before any extra glasses support. Math is in `WAREHOUSE_PRICING.md` and in the CSV.

**Not included.** Replacing their ERP. Running a recall for them. A promise of labor reduction. A glasses invoice.

**People-first.** Counters get time off the clipboard. The night shift can all record counts. The price does not rise because more of them do. The pitch is not a smaller payroll. Ziegenfelder's own public comments talk about the crew as the point of the place. We should not walk in with the opposite sentence.

## Why these prices, including what changed

Shop at $149 and Operator at $299 are the earlier recommendation. They still sit under MarginEdge at $350 and at or under WISK and MarketMan's $249 entry, and the cost model still depends on hours, not on tokens. They were not cut or raised to make room for Ziegenfelder.

What changed is the shape. A warehouse is not a $149 location. Facility is the third tier so one menu covers both. Glasses are part of whichever tier the customer is on. Robbie decided on December 7, 2026 that there is no per-pair fee. The $5 / $10 / $20 / $25 comparison remains only as a superseded note.

Savings-share stays rejected. A hardware bundle stays rejected. Per-user prices such as MRPeasy's stay rejected.

**Margins after the glasses decision.** The tier prices did not change. Pair fees were never in the $149, $299, or $1,500 contribution. Absorbing glasses adds about $6.50 a month of model, bandwidth, and light support per extra pair, with no revenue. Four extra pairs leave Shop with about $29 of contribution at one location (about 19%). About nine actively supported pairs would wipe that $55. Facility Start still has about $715 of contribution after twenty pairs. The prices still work for a normal shop and for a plant. They get thin only if one $149 shop carries a large, high-touch glasses fleet. That is a cost to watch, not a fee to put back.

## Setup fees — Robbie, December 7, 2026

**Decided.** Small shops pay a flat setup. Plants and big multi-site roll-outs do not pay a large one. Recorded as D-SETUP-1.

**Shop and Operator: $500 once per location.** That is the top of Robbie's $250 to $500 band. It matches Orderly's published **$500** activation fee in pull request #55. It is under WISK's published **$750** (food or beverage) and **$1,250** (bundle). inFlow's own pricing, as cited in that same research, requires about **$499** of onboarding on Core and above. MarginEdge's package dollars in PR #55 are a secondary reading ($500 / $750 / $2,000). MarketMan's monthly entry in that file is **$249**; a clean MarketMan setup price was not the figure used here.

Our assumed small-shop setup is still **8 hours**. At the $40 rate, that is **$320**.

- $500 covers $320 once, with $180 left. $250 would cover 6.25 hours and would miss the 8-hour assumption.
- Months of the monthly fee equal to the setup check: **$500 / $149 = 3.4 months** on the working Shop price, or **$500 / $249 = 2.0 months** if Shop moves to $249. Operator: **$500 / $299 = 1.7 months**.
- If we charged no setup, the $320 of hours would take **$320 / $149 = 2.1 months** of Shop fees, or **1.3 months** at $249, before the monthly fee had paid for the start.

**Facility and a big multi-site roll-out: setup waived, or hours after a walkthrough at $40, capped at $1,000.** A "big" roll-out here means Facility, or Operator sold across enough sites that a $500 fee per site becomes the friction Robbie wants to avoid. One or a few small shops stay on the $500 flat fee.

The superseded 80-hour plant estimate is $3,200 at $40. That is **2.1 months** of a $1,500 facility fee ($3,200 / $1,500) and **under one month** of a $3,500 fee. So the monthly price, not a separate $8,000 or $15,000 check, is what carries a heavy start. A $1,000 cap is 25 hours. If the walkthrough says the start is longer than that, we shrink the first room until the hours fit, or we do not begin. We do not exceed the cap and discover it later.

**Risk.** A plant that truly needs 80 or 200 hours will cost more than $1,000 to start. Waiving that and then doing the work loses money until the monthly contribution catches up (about $845 a month at Start, so $2,200 uncovered on an 80-hour start is roughly 2.6 months). The walkthrough is the stop. Write the hour estimate down before anyone configures a thing.

## $149 or $249 for Shop

Pull request #55's opinion, not a decision: publish Shop at **$249** per location per month because Orderly is $195, MarketMan and WISK are $249, Yellow Dog is $295 on a two-year term, and MarginEdge is $350. This file's working number has been **$149**, chosen to sit under that cluster for a small independent shop.

| | Shop at $149 | Shop at $249 |
|---|---|---|
| Where it sits | Under every invoice-and-inventory list price in that cluster. Near Square's $149 Premium plan, which is a different product. | The number MarketMan and WISK already use for one food or beverage inventory plan. Under MarginEdge's $350. |
| Setup | $500, about 3.4 months of fees | $500, about 2.0 months of fees |
| One-shop contribution at 1.5 hours, before the setup is amortized | About $55 (37%) | About $155. Card fee rises by about $3. The rest of the $100 gap is contribution. |
| People-first | Easier for a shop whose whole tech bill is near TouchBistro's $196 average. | Still one flat location price, not a per-worker price. Harder for the smallest stand. |
| What breaks it | Eight hours a month of review, not 1.5. | Same hour problem, with more room. PR #55's sketch: two hours at $40 leaves room; eight hours does not. |

**This file does not pick.** Both stay open as D-PRICE-SHOP. **OPINION, medium:** make **$249** the list price and keep the eight free weeks for the Utah shop. $149 is below the category PR #55 just documented, so it looks like a lighter product than the statement we say is included. $249 matches a price the market already compares, and the $500 setup is then two months of fees instead of three and a half. Keep $149 only if James and Robbie would rather the first shops feel the lower bill. Evidence that would reverse that: the Utah owner will not pay $249 after the free weeks, or the real review time is so long that even $249 does not pay for it.

## Ziegenfelder, and the pilot

**VERIFIED from public sources, December 7, 2026.** Robbie named The Ziegenfelder Company. The pages agree with Wheeling as a base and with more than one plant. They do not agree on a single headcount or a single output number.

- Newsweek, March 25, 2026: Twin Pops, made in Wheeling, West Virginia. Kevin Heller quoted as president. Retail bag price discussed around $3.78 to $3.99. Wholesale-to-retail product, not a scoop shop.
- The Intelligencer, July 8, 2022: Wheeling plant at 87 18th Street, described as running around the clock, about 200 people there, purchase by the Armstrong Group of Butler, Pennsylvania, and plants also in Chino, California, and Denver, Colorado.
- Ziegenfelder's contact page: P.O. Box 6645, 87 18th Street, Wheeling, WV 26003.
- A company page dated July 2, 2024: bonus story citing on the order of 150 people in Wheeling and about 200 at the other two factories. That headcount does not match the 2022 article. Use "a few hundred people across plants," not a precise roster.
- WTRF, July 20, 2026: operations director Jason Davis, production floor about 50°F, freezer room about 40°F, "more than a million frozen treats" from Wheeling. WTRF, May 14, 2026, quotes a "more than 700 million cases" line for May through September. Those cannot both be a careful statistic. **Do not use either number in a proposal.**

**NOT FOUND:** their WMS or ERP, their SKU count, their pallet count, and which of the three plants a first project would enter. Public retail product plus multiple plants is enough to put them on Facility and not on Shop. It is not enough to know whether Start or Grow is the right band.

**Pilot offer, draft, D-TIER-1.** One facility, they choose which building. Ninety days. **Setup waived.** Then **$1,500 per month**, month to month, Start band until a walkthrough shows they are past it. The earlier **$4,000** onboarding draft is superseded. If the walkthrough shows the start would take more than about 25 hours of us ($1,000 at $40), we narrow the room we take on, or we stop. We do not bill past the cap and we do not quietly start an unpaid project. Includes the Facility list above. We do not replace whatever system already keeps their books. A person at the plant signs the count. We do not ask them to cut staff. If the walkthrough shows Grow volume, stop and re-quote the monthly fee before $1,500 becomes a habit.

This draft is not to be spoken, mailed, or texted until James and Robbie accept it. The conversation outline in `WAREHOUSE_PRICING.md` still says the dollars come after the walkthrough, in writing.

## ARR, both motions

| Offer | ARR |
|---|---|
| One Shop location | $1,788 |
| One Operator location | $3,588 |
| 559 Shop locations | about $999,000 |
| One Facility Start | $18,000. Setup waived, or at most $1,000 after a walkthrough. The old $8,000 and the $4,000 pilot draft are superseded. |
| Three Facility Start buildings | $54,000 a year |
| 56 Facility Start buildings | about $1,008,000 |

A Ziegenfelder-sized logo is tens of thousands a year, not the $1M shop path and not $10M. Keep both motions. Do not price a plant as a shop to make the logo look like the $1M plan.

## Red team

The Facility price can be too small for a multi-plant manufacturer and too large for a copacker we have not seen. The 12-hour assumption is the weak joint. If Wheeling needs 40 hours of us a month, $1,500 loses money (the ceiling in the warehouse note is about 33 hours). The other failure is walking in as a new ERP. They may already have one. The pilot scope is one cold room and the lots that move through it.

Shop and Operator fail if our hours run long, which was already true before this page existed. The three-tier menu does not fix a slow close. It only stops us from sending a plant the scoop-shop price.
