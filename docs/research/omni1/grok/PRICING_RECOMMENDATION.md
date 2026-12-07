# Pricing recommendation — people first, and a bill that can pay for the human

**Purpose:** One recommendation Robbie and James can accept, reject, or change. The evidence sits in the partial Track 2 and Track 7 files. The arithmetic sits in `pricing_model.csv`.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high on competitor list prices that were read from vendor pages. Medium on what a small shop will pay, because survey averages and vendor price lists describe different populations. The cost-to-serve figures are estimates. The recommendation is an opinion.
**Related documents:** `02_market_and_money.md`, `07_business_model_and_gtm.md`, `pricing_model.csv`, `DECISIONS_FOR_HUMANS.md`, `docs/food_industry_operator.md`, pull request #53

## The recommendation

**OPINION, medium.** Sell a flat **Shop Rate of $149 per location per month**, month to month, with no setup fee, no per-invoice fee, and no annual lock-in.

Offer a second published tier, the **Operator Rate at $299 per location per month**, only when The Collective actually prepares the monthly close with the shop. Same terms: month to month, no setup fee, no usage meter.

Do **not** sell a savings share, a discount for cutting staff, a hardware bundle, or a "free software, higher card rate" plan.

**Pilot.** The first Utah ice cream shop pays **$0 for eight weeks**, then the Shop Rate, if they will log minutes and sign one inventory statement. If that shop's sales are clearly under about $200,000 a year, James and Robbie should choose $99 or a pause before the $149 bill starts. That threshold is a judgment, not a measurement of the shop. See D-PRICE-1 and D-PRICE-2.

### One-line people-first rationale

A flat month-to-month fee pays us to keep a person on the statement, and the bill does not get cheaper if the shop cuts staff.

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

**Shop Rate.** $149 per location per month. Cancel any month. No setup fee.

Includes a place for the shop's items and invoices, a suggested count, and a monthly inventory statement that someone on our side reviews before it is treated as final. Up to 80 documents a month. If you send more, we talk. We do not add a surprise per-page fee.

**Operator Rate.** $299 per location per month, same rules, when you want us to draft the monthly close with you.

**What this is not.** It does not cut your staff, place orders, file taxes, or run the shop. Ember is not the product on this page. Glasses are optional and are not in the price.

**The first line under the price.** You can leave at the end of any month. The price on this page is the price.

## What would change this

- The pilot's logged review time stays above about 3 hours a month after the first statement. Then $149 does not pay for the human, and the offer should be the Operator Rate or a narrower statement.
- The owner will not pay $149 after the free weeks. Then try $99 or wait. Do not "make it up" with a lock-in or a share of savings.
- A year of signed statements shows a measured surplus both sides trust, large enough that a capped share is real money. Then reopen model C. Not before.
- James and Robbie want a different lead price. The sheet is built so another price can be dropped in. The people-first tests stay either way.
