# Pricing recommendation — people first, and a bill that can pay for the human

**Purpose:** One recommendation Robbie and James can accept, reject, or change. The evidence sits in the partial Track 2 and Track 7 files. The arithmetic sits in `pricing_model.csv`.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high on competitor list prices that were read from vendor pages. Medium on what a small shop will pay, because survey averages and vendor price lists describe different populations. The cost-to-serve figures are estimates. The recommendation is an opinion.
**Related documents:** `02_market_and_money.md`, `07_business_model_and_gtm.md`, `pricing_model.csv`, `DECISIONS_FOR_HUMANS.md`, `docs/food_industry_operator.md`, pull request #53, `PRICING_3_TIER_SYSTEM.md`

**Superseded for the offer, kept as the record.** A later note the same day, `PRICING_3_TIER_SYSTEM.md`, is the single three-tier price. The $149 and $299 figures below become the Shop tier and the Operator tier inside that system. They were not thrown out. The Facility tier is new. Read the three-tier file for what to say to a shop or to Ziegenfelder. This file still holds the cost math, the people-first tests, and the glasses addendum.

## The recommendation

**OPINION, medium.** Sell a flat **Shop Rate of $149 per location per month**, month to month, with no setup fee, no per-invoice fee, and no annual lock-in. **Superseded on setup:** Robbie later set a $500 setup for Shop and Operator. See `PRICING_3_TIER_SYSTEM.md`. This sentence stays as the earlier recommendation.

Offer a second published tier, the **Operator Rate at $299 per location per month**, only when The Collective actually prepares the monthly close with the shop. Same terms: month to month, no setup fee, no usage meter.

Do **not** sell a savings share, a discount for cutting staff, a hardware bundle, or a "free software, higher card rate" plan.

**Pilot.** The first Utah ice cream shop pays **$0 for eight weeks**, then the Shop Rate, if they will log minutes and sign one inventory statement. If that shop's sales are clearly under about $200,000 a year, James and Robbie should choose $99 or a pause before the $149 bill starts. That threshold is a judgment, not a measurement of the shop. See D-PRICE-1 and D-PRICE-2.

### One-line people-first rationale

A flat month-to-month fee pays us to keep a person on the statement, and the bill does not get cheaper if the shop cuts staff.

Device and connection notes are in the addendum at the end of this file. Robbie decided on December 7, 2026 that glasses are not a priced item. The $10-per-extra-pair recommendation in that addendum is superseded. The location rates are unchanged. A second system connection can still be $20. The addendum's research is kept.

### What "people first" means here

Robbie's working definition, used as given and then tightened:

- The mission is to free managers from back-office work so real people stay customer-facing. The product is time back on the floor, not a smaller payroll.
- The price has to be fair for a small independent shop. The first pilot is a Utah ice cream shop. Smoothie and juice shops are next. A restaurant group is not the first buyer.
- The price must not reward cutting staff. We do not discount, rebate, or measure success in labor hours removed.
- The price must be honest: one number, what it includes, how to cancel, and no fee that appears only after signup.

Refinement this session adds: people first also means we can afford the human who checks the statement. A price that looks kind and then forces us to skip that check fails the mission in `docs/food_industry_operator.md`. The shop is paying for a number a person can stand behind, not for the cheapest bot.

## Price points

| Offer | Price | What they get | What they do not get |
|---|---|---|---|
| Pilot, first shop only | $0 for eight weeks, then the Shop Rate | One item list, one count, one statement a person signs, a log of minutes | A promise of savings, a glasses requirement, a public case study until they agree |
| Shop Rate | $149 per location per month | Invoice intake up to 80 documents a month, a suggested count, a monthly statement, a person on our side who reviews it before it is called final | Orders placed for them, tax filing, a labor cut, unlimited custom reporting |
| Operator Rate | $299 per location per month | Shop Rate, plus we draft the monthly close with them (beginning, purchases, waste, sold-or-used, ending) | Anything the Shop Rate excludes. This is not "Ember runs the shop." |
| Not offered | — | Savings share, per-scan overages, non-refundable annual prepay, setup surprises, a fee that drops if headcount drops | — |

The 80-document line is a workload guard, not a toll. If a shop crosses it, a human calls. The model does not auto-bill an overage. **ASSUMPTION:** a single ice cream or juice shop will usually be under 80 vendor documents a month. That has not been counted at the pilot shop.

Annual prepay is not in the recommendation. MarginEdge's own FAQ says the annual plan is paid up front and is not refunded if the shop cancels early (read December 7, 2026, on their pricing page; logged in `SOURCES.md` from the Track 9 session the same day). That is the pattern to avoid. If an annual option is added later, it should be a convenience discount a shop can leave without a penalty, or it should not exist. Decision D-PRICE-3.

## Why these numbers

**They sit under the published back-office list prices and inside a small shop's fee tolerance.** Same-day vendor pages: MarginEdge $350 per location per month ($315 if prepaid annually), MarketMan from $249, WISK food-only $249 plus a $750 setup fee, Square restaurant software $0 / $49 / $149, 7shifts labor tools from $0 to $134.99. Toast software starts at $0 or $69 and then adds processing, hardware, and a contract. Detail and conflicts are in `02_market_and_money.md`.

**$149 a month is $1,788 a year.** On the Baskin-Robbins 2026 Item 19 figures reported by FDD compilers (average gross sales $526,669; fourth-quartile average $263,978), that fee is about 0.34% of sales at the average and about 0.68% at the fourth-quartile average. Those shops are franchise ice cream shops, not the pilot. The pilot's sales are **NOT FOUND**.

**The cost that matters is our hours, not the model API.** At Claude Haiku 5.5 list prices (Anthropic pricing page, December 7, 2026), a heavy invoice month is on the order of dollars, not hundreds of dollars. The estimate used in the sheet is $3 per location per month. Hosting is an assumption: $25 a month plus $1.50 per location, shared. Card fees are an assumption of 3% plus $0.30.

At **$40 an hour** (national median food-service manager wage of $33.36, May 2025, times a 1.20 burden), model A breaks even at **about 2.9 hours** of paid review per month when one shop carries the whole hosting box. The planning case uses **1.5 hours**. That case contributes about **$55 a month (37%)** at one shop and about **$79 a month (53%)** at 50 shops. If review drifts to 3 hours, shop 1 loses money. Model B at 4 hours and $299 contributes about **$100 a month (34%)** at one shop and breaks even near **6.5 hours**.

Onboarding is assumed at 8 hours, $320 of that same rate. At the 1.5-hour steady state, shop 1 earns that back in about **6 months**. The eight-week free pilot costs about **$350** on that rate (8 hours plus the small box and tokens) if we count the time, and only the box and tokens if the founders' time is unpaid cash. Either way it is a learning cost, not a loss leader we should repeat for every shop.

## ARR path

Explicit inputs, all in `pricing_model.csv`.

| Goal | How | Locations | What has to be true |
|---|---|---|---|
| $1M ARR | Shop Rate only, $149 | 559 | 149 × 12 × 559 = $999,492. About 3% of the 18,756 IBIS ice-cream plus juice-and-smoothie businesses (12,781 in 2025 plus 5,975 in 2026). |
| $1M ARR | 70% Shop Rate, 30% Operator Rate, blend $194 | 430 | 194 × 12 × 430 = $1,001,040. The 70/30 mix is an illustration, not a forecast. |
| $10M ARR | Shop Rate only | 5,593 | About 30% of that same IBIS beachhead. **OPINION:** do not plan $10M inside ice cream and smoothie shops alone. |
| $10M ARR | Same 70/30 blend | 4,296 | Still a large share of the beachhead. Needs coffee, QSR, or more Operator Rate shops. |
| $100M ARR | Not planned | on the order of 40,000 locations at the blend | Track 2 asks the question. This partial file does not invent a US restaurant count. **NOT FOUND:** a primary location count for all US restaurants that this session opened. $100M is outside the first market. |

Reviewer capacity is the quiet constraint. 559 shops at 1.5 hours each is about 839 hours a month. A reviewer with about 140 hours a month of review time covers on the order of 90 shops, not 559. The contribution math already pays that reviewer at $40 an hour. It does not also pay a second layer of management, insurance, or a founder salary. One $80,000 cash salary, after the reviewer time is already in the contribution, needs on the order of 80 or more shops at the 50-shop contribution (about $79 × 12 = $948 per shop per year; $80,000 / $948 ≈ 84). That salary math is an estimate on top of an assumption.

## People-first test

| Test | Shop Rate $149 | Operator Rate $299 | Savings share |
|---|---|---|---|
| Does it make a shop want to cut staff? | No. The bill does not move when headcount moves. | No, for the same reason. The risk is different: we might talk about "hours saved" in a way that sounds like a layoff. The copy below does not. | It can, if "savings" includes labor. Even if labor is excluded, a share of food cost can push smaller portions. Fail unless labor is excluded in writing and portion cuts are not the pitch. |
| Is it fair to the smallest shop? | Fairer than $249–$350 list prices. Still a real bill. A shop well under $200,000 in sales should not be handed $149 without a human look. | Harder. $3,588 a year is a bookkeeper-sized fee. Right only when we are actually doing that work. | Unfair in a different way: the bill moves, and at ice-cream scale the expected share (about $53 to $105 a month in the worked examples) does not match the work, so we would be tempted to add a high floor. A high floor plus a share is a trick. |
| Does our revenue move with the shop's success? | Weakly. We get paid in a bad month too. Month-to-month cancel is the safety valve. | Same. | Strong on paper, weak in practice. The dollars of measurable surplus at a small shop are in the low thousands a year, and we cannot yet measure them. |

**Red team of the Shop Rate.** A skeptical owner says $149 is another subscription on top of Square, and TouchBistro's full-service owners already average $196 a month for all technology (survey October 2025, report dated 2026). They are right that $149 is a large share of that average. The counter is that MarketMan and WISK publish $249 and have customers, so some independents pay more than the average. Those customers may not be a one-tub ice cream stand. If the pilot owner says no to $149 after the free weeks, the price is wrong for this segment and should drop or the offer should wait. That result would change the recommendation.

**Red team of the Operator Rate.** It matches the repo's line that the customer pays for the outcome and that we run the process. It also recreates a services firm. At 4 hours a month the margin is real. At 8 hours it is not. If the first three shops all need the Operator Rate and all run over 6 hours, we should stop selling it until the statement is faster.

**Red team of rejecting savings share.** It is the model that sounds most aligned with "we only win if you win." The math says the aligned bill is too small and too noisy to fund a reviewed statement, and the incentive to define savings in our favor is the opposite of a number the owner can stand behind. Revisit only after a shop has a year of signed statements and a definition of surplus both sides accept. Even then, cap it at the Shop Rate so it cannot become the expensive surprise.

## Pilot plan

1. The shop is the Utah ice cream shop already named in internal docs. Do not name it on the website. No publicity consent was found (same gap as Track 9).
2. Eight weeks. They give an item list, the places things live, invoices or a photo of invoices, and one count a person says is right. Glasses are not required. A phone note is enough, per `docs/food_industry_operator.md`.
3. We produce one statement: beginning, purchases, waste, sold-or-used, ending, and the gap if it does not balance. A person signs it. We log our hours and their minutes.
4. Cash price during the eight weeks: $0. Then the Shop Rate, unless D-PRICE-2 says the shop is too small.
5. What we will not promise: a food-cost percentage, hours back, or that the second month will match the first. The case study, if they later allow one, is the signed statement and the minutes, not a marketing lift.

## Pricing-page copy (draft only)

This is not on the website. Do not publish it until James and Robbie accept a price.

**Headline.** One price for the month. A person still signs the number.

**Shop Rate.** $149 per location per month. Cancel any month. No setup fee. The "no setup fee" words here are superseded by the $500 Shop setup in `PRICING_3_TIER_SYSTEM.md`.

Includes a place for the shop's items and invoices, a suggested count, and a monthly inventory statement that someone on our side reviews before it is treated as final. Up to 80 documents a month. If you send more, we talk. We do not add a surprise per-page fee.

**Operator Rate.** $299 per location per month, same rules, when you want us to draft the monthly close with you.

**What this is not.** It does not cut your staff, place orders, file taxes, or run the shop. Ember is not the product on this page. Glasses are optional and are not in the price.

**The first line under the price.** You can leave at the end of any month. The price on this page is the price.

## What would change this

- The pilot's logged review time stays above about 3 hours a month after the first statement. Then $149 does not pay for the human, and the offer should be the Operator Rate or a narrower statement.
- The owner will not pay $149 after the free weeks. Then try $99 or wait. Do not "make it up" with a lock-in or a share of savings.
- A year of signed statements shows a measured surplus both sides trust, large enough that a capped share is real money. Then reopen model C. Not before.
- James and Robbie want a different lead price. The sheet is built so another price can be dropped in. The people-first tests stay either way.

## Addendum — December 7, 2026 — glasses pairs and AI connections

**Superseded the same day by Robbie.** He decided there is no glasses add-on: no per-pair fee, no $10 extra pairs, and no cap. Glasses a customer uses are part of their tier. The sections below are the analysis that led up to that decision. They are not the offer. See D-PRICE-5.

**Purpose:** Answer Robbie's request to consider $5, $20, or $25 a month per pair of glasses and per AI connection, without turning the bill into a tax on staff.
**Status:** research. This addendum does not replace the location rates above.
**Related:** `pricing_model.csv` rows named `addon_*`, `EMBER_WHERE_SHE_LIVES.md`, `DECISIONS_FOR_HUMANS.md` items D-PRICE-5 and D-PRICE-6.

### Updated recommendation

**OPINION, medium.** Keep the Shop Rate at $149 per location. That price already includes the phone and **one pair of glasses**. Each **additional** pair is **$10 per month**. After four paid extra pairs (five pairs on the shop), further pairs are included. The shop buys the glasses. We do not sell the hardware and we do not add a monthly fee for the first pair.

**One system connection is included** (the POS, a spreadsheet, or whatever they already use). Each **additional** named connection (a second system: accounting, or a distributor) is **$20 per month**, and the third extra connection is included. The AI itself is not a connection fee. Ember and the model behind her are part of the location rate. See `EMBER_WHERE_SHE_LIVES.md`.

Do not lead with $5, $20, or $25 per pair. $5 does not cover a short support call. $20 and $25 rhyme with Toast's extra-terminal fee and will make a shop leave the second pair in a drawer.

### What comparable products actually charge

| Pattern | What was published | How it maps to us | Label |
|---|---|---|---|
| Per person, monthly | 7shifts Payroll, read December 7, 2026 on 7shifts.com/pricing: **$6 per month per employee paid**, on top of the location plan | This is a per-worker meter. It fits payroll. It is the pattern to avoid for glasses, because every person who wears a pair would raise the bill. | VERIFIED earlier the same day |
| Extra device, monthly, on top of hardware | WHICHpos, October 20, 2026, citing Toast checkout: extra terminal or handheld **+$50 a month**; Toast Go 3 cellular **+$70 a month**. Ginger, September 2026, citing vendor pages: Toast Go 3 hardware **$599**. Toast's own pricing page, read earlier today, says additional charges apply for subsequent devices and does not print the $50 on that page. | A second device can carry a real monthly software fee. $50 is a terminal fee, not a glasses fee. Treat $50 as secondary until we read it on a Toast checkout ourselves. | Secondary for the $50. The "additional charges apply" line is VERIFIED on Toast's pricing page. |
| Hardware you buy, software separate | Square Handheld **$399** or $37 a month for 12 months. Square Terminal **$299** or $27 a month for 12 months. squareup.com, December 7, 2026. The monthly figure is financing (Block credit sale, 15% APR in the footnote), not a forever SaaS seat. Square Free software is $0 per location. | The shop can own the device. The monthly number ends. Our glasses fee should not pretend to be a loan. | VERIFIED |
| No monthly fee for the glasses | Meta's Ray-Ban page, December 7, 2026: Gen 2 from **$379**, Gen 3 from **$449**. FAQ: there is **no monthly fee**; camera and Meta AI are included with the purchase. | A shop that already bought glasses has been told the glasses have no subscription. A $25 "pair fee" from us will feel like we added the fee Meta refused to charge. **NOT FOUND:** a Meta business, fleet, or MDM plan for Ray-Ban. | VERIFIED for the consumer page. Business fleet NOT FOUND. |
| Fleet software, per device, with a minimum | Esper MDM, esper.io/pricing, December 7, 2026: **$2, $4, or $6 per device per month**. Contracts have a **25-device minimum**. | Useful as a cost of managing devices, useless as a price for a shop with two pairs. We should not copy the minimum. | VERIFIED from the pricing page content |

### Our cost to serve one active pair

The repo does not promise continuous video from the glasses. `AGENTS.md` says not to assume a stream. A count is a set of photos or a typed count. This estimate is a photo walk, not a livestream.

**ASSUMPTION, low confidence, replace with the pilot log:** 12 counts a month, 15 photos each, about 1,500 input tokens and 300 output tokens per photo.

On the model named in `Ember/service/server.js`, `gpt-4.1-mini`, OpenAI's model page lists **$0.40 per million input tokens and $1.60 per million output tokens** (page also marks that model deprecated). December 7, 2026.

- Input: 12 × 15 × 1,500 = 270,000 tokens × $0.40 / 1,000,000 = **$0.11**
- Output: 12 × 15 × 300 = 54,000 tokens × $1.60 / 1,000,000 = **$0.09**
- A ten-times retry and a larger image budget is still about **$2**

Bandwidth for those photos, at a rough 1.5 MB each, is under a gigabyte a month. **ASSUMPTION:** well under **$0.50**. A livestream would be a different product and is not priced here.

Support is the real cost. **ASSUMPTION:** 0.1 hour a month of our time per extra pair, averaged across pairs that need nothing and pairs that need a call. At the $40 rate already in the sheet, that is **$4**.

Planning cost per extra pair: **about $6 to $7** before the card fee ($2 model + $0.50 bandwidth + $4 support). Card fee assumption 3% + $0.30 is $0.45 at $5, $0.60 at $10, $0.90 at $20, and $1.05 at $25.

| Add-on | Price | Variable cost at one shop | Contribution | People-first note |
|---|---|---|---|---|
| $5 per extra pair | $5 | about $6.95 | about **−$2** | Too cheap to support. We would skip the help call. |
| $10 per extra pair | $10 | about $7.10 | about **$2.90 (29%)** | Covers a light support touch. Small enough that a second pair is not a hiring decision. |
| $20 per extra pair | $20 | about $7.40 | about **$12.60 (63%)** | Healthy margin. Starts to feel like a seat license. |
| $25 per extra pair | $25 | about $7.55 | about **$17.45 (70%)** | Closest to Robbie's high end. Worst fit for "give every closer a pair." |

Rows are in `pricing_model.csv`. The location hosting box is not loaded again onto the pair. That would double-count the $25 base.

### Options that were compared

1. **$5, $10, $20, or $25 on every pair, including the first.** Rejected. The phone is supposed to be enough (`docs/food_industry_operator.md`). Charging for the first pair tells the shop glasses are mandatory.
2. **N pairs included, then a fee.** This is the recommendation. N = 1 pair included. Phone is always included and is not a pair.
3. **Per AI connection.** Robbie's "AI connection" can mean two different things. The model that answers is included in $149. A connection we set up to Square, QuickBooks, or a distributor is labor. One included. Further ones $20, because the worked connection cost is mostly a setup and a break-fix hour, not tokens. **ASSUMPTION:** 0.25 hour a month to keep an extra connection healthy, $10 of the $40 rate, plus about $1 of calls and $0.90 of card fee. Contribution on a $20 connection is about **$8**. A $5 connection does not pay for that hour fragment.
4. **Everything included in the location rate.** Cleanest people-first design. We would do this if support for pairs stays near zero. It is the fallback if James and Robbie dislike any per-pair line. Opinion: keep the $10 line so a shop with ten pairs is not a silent cost, and cap it so it cannot become payroll.

### People-first test

A per-pair fee is a per-worker fee whenever each worker has their own glasses. The shop then saves money by sharing one pair or by leaving people off the tool. That fights the mission. Staff who cannot wear the glasses do more clipboard work, or the manager keeps the only pair and goes back into the freezer.

How this recommendation avoids that:

- The phone is free. Nobody needs glasses to be on the count.
- The first pair is inside $149. Trying glasses does not raise the bill.
- The cap stops the fee at four extra pairs. A Saturday crew of eight is not eight times the add-on.
- We do not discount $149 when headcount falls, and we do not raise $149 when headcount rises.
- We do not charge per person for Ember. One shop, one Ember relationship, separate data for that shop when shop data exists. That split is a decision, D-EMBER-2.

**Red team.** The cap is a hole. A 20-location group could put five pairs in each shop and never pay more, and our support cost would scale with pairs. If that happens, revisit the cap for groups only, not for the first ice cream shop. The other attack: $10 is still a seat fee, and a skeptical owner hears "per pair" as "per person" no matter the cap. If the pilot shop reacts that way, drop the add-on and include two pairs in $149. What would change the $10 figure is a log that shows extra pairs costing us closer to $20 of support, or a log that shows they cost almost nothing.

### ARR effect

The $1M and $10M paths in the first half of this file do not depend on glasses. They still stand for phone-only shops and for shops with one included pair.

| Case | Extra ARR on 559 Shop Rate locations | Share of the ~$999,000 location ARR |
|---|---|---|
| Nobody buys an extra pair | $0 | 0 |
| 30% of shops buy one extra pair at $10 | 168 shops × $120 = **$20,160** | about 2% |
| Every shop pays $25 on two pairs (rejected) | 559 × 2 × $25 × 12 = **$335,400** | about 34% |

The rejected case is how a device fee starts to look like the business. It is also how we would pressure shops to buy fewer pairs. Do not put $10M plans on pair fees.

Draft line for a future pricing page, still not published: "The phone is included. The first pair of glasses is included. Each extra pair is $10 a month, and we stop charging after four extra pairs. One connection to a system you already use is included. Another system is $20 a month."
