# Track 2 — Market and the money (partial: pricing)

**Purpose:** The pricing-relevant half of Track 2: what shops pay, what their time and waste are worth, and the location counts that feed the ARR math. This is not a full market-size study.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high on vendor list prices and on the BLS national manager wage. Medium on industry business counts taken from public FAQ lines of a paid research firm. Low on hours and on waste as applied to a Utah ice cream shop.
**Related documents:** `07_business_model_and_gtm.md`, `PRICING_RECOMMENDATION.md`, `pricing_model.csv`, `SOURCES.md`, `docs/food_industry_operator.md`

This file is partial. Out of scope here: a full TAM growth and churn series, coffee-shop counts, a primary count of all US restaurants, and a $100M go-to-market plan. The $1M and $10M paths are in the recommendation and the CSV. A $100M sketch is marked as outside the beachhead.

## Top findings

1. **VERIFIED, high.** Published monthly list prices for one location, read December 7, 2026: MarginEdge $350 ($315 if prepaid annually), MarketMan Starter $249, WISK food-only or beverage-only $249 with a published setup fee of $750, Square restaurants $0 / $49 / $149, 7shifts $0 / $39.99 / $79.99 / $134.99, Toast software from $0 (pay-as-you-go) or from $69. Nory and Restaurant365 did not show a price list on the pages opened. Sources and the same-day Track 9 reads are in `SOURCES.md`.
2. **VERIFIED, medium.** TouchBistro's 2026 American State of Restaurants report, fieldwork October 2–25, 2025, more than 600 full-service owners and managers, puts average monthly technology spend at $196. That is all technology, not back-office software, and it is full service, not ice cream.
3. **VERIFIED, high for the national figure.** BLS Occupational Outlook Handbook: median pay for food service managers was $69,390 in May 2025, $33.36 an hour. Utah secondary compilations of BLS OEWS May 2025 say a median of $69,480. The national primary figure is what the model uses.
4. **ESTIMATE, low.** Planning time for inventory work at one small shop: 3 hours a week, inside a range of about 2 to 4. A vendor blog attributes "about three hours weekly" to an Oracle and Technomic finding this session did not open. A different vendor-adjacent claim of 17 hours a week is a broader task list at multi-unit managers. They were not averaged.
5. **ESTIMATE, low, and the reason savings-share fails at this size.** Using a 4% surplus on purchases only as a ceiling, and an assumed 30% food cost, a shop at about $264,000 in sales has on the order of $3,200 a year of that surplus. Twenty percent of it is about $53 a month. That does not pay for a reviewed statement.

## What operators pay today

### Back-office and adjacent list prices

Carried from vendor pages. MarginEdge, MarketMan, Toast, Square, and 7shifts were read earlier on December 7, 2026 in the Track 9 session (pull request #53) and are logged in `SOURCES.md`. WISK was read this session from the public pricing page content.

| Vendor | Published price for one location | Terms that matter | Label |
|---|---|---|---|
| MarginEdge | $350 per month, or $3,780 a year ($315 a month) | Unlimited invoices on their page. Annual prepay is not refunded if the shop leaves early, per their FAQ. Toast shops can also owe Toast a 10% pass-through and a $50 Restaurant Management Suite. | VERIFIED |
| MarketMan | Starter $249, Growth $299, Enterprise from $449 per month | Starter includes 50 AI invoice scans a month. Growth includes unlimited scanning. | VERIFIED, homepage |
| WISK | Food or beverage $249; food and beverage bundle $399 per month | Setup fee published: $750 single venue for food or beverage, $1,250 for the bundle. Annual billing is advertised at 17% off. | VERIFIED for the monthly figures and setup table on the pricing page. A secondary page (TechYorker, November 18, 2026) also says 75 AI invoices and 1,000 SKUs. That cap was **not** in the pricing-page extract used here. |
| Square restaurants | $0, $49, $149 per location per month | "No locked-in contracts" on the restaurants page. Hardware is extra. | VERIFIED |
| 7shifts | $0, $39.99, $79.99, $134.99 per location per month | Labor and scheduling, not inventory. 14-day trial, no card to start. New-customer pricing, subject to change. | VERIFIED |
| Toast | Software from $0 per month on pay-as-you-go, or Point of Sale from $69 | $0 is the software headline. Processing, hardware, inactivity fees, and a term that is typically 24 months sit around it. xtraCHEF inventory is an add-on. A dollar price for xtraCHEF was **NOT FOUND** on the pricing page. | VERIFIED |
| Nory | No price list on the homepage | Secondary blogs say quote-only and mention a calculator figure of £299. Not used as Nory's price. | VERIFIED that the list is absent. The £299 figure is secondary and is not a planning price. |
| Restaurant365 | No price on the homepage fetch in Track 9 | Demo with the prospect's numbers. | Price NOT FOUND |
| Intercom Fin (adjacent, outcome pricing) | $19 per seat per month plus $0.99 per outcome | A real outcome meter in another industry. Included so "pay for results" is not abstract. | VERIFIED, Track 9 |
| Claude consumer (not our cost) | Pro $20 a month or $17 on the annual plan | What a person pays to chat. Not a shop system of record. | VERIFIED, Track 9 |

**Conflict to keep visible.** TouchBistro's full-service average of $196 a month is total technology. MarketMan, WISK, and MarginEdge ask $249 to $350 for back office alone, and they publish customer counts in the thousands (MarketMan 15,000+ restaurants, MarginEdge 12,000+ restaurants, both vendor claims). The survey average is stronger for "what a typical full-service operator reports spending on everything." The price lists are stronger for "what a shop that wants invoice and inventory software is asked to pay." Recommended planning band for a published back-office fee aimed at independents: **$149 to $249 a month**, under MarginEdge and at or under WISK and MarketMan's entry, with $149 as the people-first end of that band. Confidence: medium.

### What they refuse

Evidence is indirect. No study opened this session asked ice cream owners for a maximum willingness to pay.

- Toast's own pricing FAQ says the initial term is typically 24 months and an early termination fee typically applies. That is a sourced example of the lock-in this project is not copying. **VERIFIED.**
- MarginEdge's annual plan is non-refundable if cancelled early. **VERIFIED** from their FAQ.
- WISK publishes the setup fee instead of negotiating it in private. Publishing a fee is more honest than hiding one. A $750 setup on a $249 plan is still three months of fees before the first month, which is a hard ask for a seasonal stand. **OPINION:** we should not copy the setup fee.
- MarketMan's Starter plan meters AI invoice scans at 50 a month. A meter teaches the shop to send fewer documents. Our job is to read the documents. **OPINION:** do not meter invoices.

**NOT FOUND:** a primary survey of independent ice cream or juice shops stating a price they will not pay.

## Labor hours and the dollar value

| Claim | Label | Why it is or is not our number |
|---|---|---|
| About three hours a week managing inventory at independent restaurants, attributed by WISK's blog to Oracle Hospitality and Technomic | Secondary | The blog was read December 7, 2026. The underlying survey was not. WISK sells inventory software, so the citation is not independent. |
| 17 hours a week on manual inventory tasks, SynergySuite "2026 manager time audit," as described by ClearCogs | Secondary, different scope | Counts, invoice reconciliation, data entry, and order planning, aimed at multi-unit general managers. Too wide for one ice cream shop. |
| Paper counts of four hours or more, and under an hour with a matched count sheet, Restaurant Velocity, their own audits | Secondary, weak | No sample size in the extract. Useful as a method note (same day, sheet in shelf order), not as a statistic. |
| Fourth and QSR Magazine, early 2026, n=112, margin of error about 9 points | VERIFIED for what it measured | Half of respondents reported food-cost forecast variance under 5%. Over half oversee 20 or more locations. Not a time study. Top stated driver of inventory variance was waste or spoilage (54%, up to three choices). |

**Recommended planning figure:** 3 hours a week, range 2 to 4, for inventory-related work at one small shop. Confidence: low. Do not put it on a website.

Dollar value at the BLS median, no burden: 3 × 52 × $33.36 = **$5,204 a year**. The Shop Rate is $1,788 a year, about a third of that wage value **if** the product actually removed the three hours. It has not. With the 1.20 burden used in the cost model ($40 an hour), the same three hours are 3 × 52 × $40 = **$6,240 a year**.

Utah secondary sources (WhereToEarn and America by Numbers, both citing BLS OEWS May 2025) put the Utah median at $69,480, about $33.40 an hour. That is close to the national $33.36. The national handbook figure is the stronger source because this session opened the BLS page. The Utah pages were not the BLS table itself. Recommended wage for planning: **$33.36 an hour before burden, $40 after.** Confidence: high on the national median, medium on using it for a Utah owner-operator who may not pay themselves that wage. An owner-operator's cash wage can be lower. Their opportunity cost on a Saturday can be higher. The model uses $40 so we do not pretend review is free.

## Waste and the savings-share ceiling

Two ReFED figures, both accessed December 7, 2026. They do not measure the same thing.

- U.S. Food Waste Pact 2025 data report (2024 data): corporate dining (business and industry), food efficiency rate **3.99%** of food purchases. Signatories are a selected group. The report says this is not all foodservice. Produce was much higher (13.52%). **VERIFIED** as that report's number. Poor fit for a retail ice cream shop.
- ReFED foodservice fact sheet, 2024 data: surplus food from foodservice valued at **$157 billion**, "equivalent to 14% of foodservice sales." **VERIFIED** as the fact sheet's claim. This includes a much wider surplus than unutilized back-of-house ingredients.

**Recommended figure for a pricing test only:** 4% of purchases as a ceiling on addressable ingredient surplus, labeled ESTIMATE, confidence low, and not a forecast of what we will save. Food cost at 30% of sales is an **ASSUMPTION**. The Baskin Item 19 compilations say the FDD does not deduct cost of sales.

Worked examples, also in the CSV:

- Sales $264,000 × 0.30 × 0.04 = $3,168 a year. A 20% share is $634 a year, **$53 a month**.
- Sales $527,000 × 0.30 × 0.04 = $6,324 a year. A 20% share is **$105 a month**.

Model A costs the shop $149 and, in the planning case, still leaves us about $55 after a human review. Model C's expected bill does not cover that review. That is the quantitative reason to reject savings-share as the offer. It is also why a vendor's "save 5% of food cost" tile (MarketMan's homepage, same day) must not become our price justification. MarketMan's own FAQ says "typically 3–5%," which is a range, and it is still their claim.

## Location counts for the ARR path

| Count | Figure | Label | Note |
|---|---|---|---|
| US ice cream shop businesses, 2025 | 12,781 | VERIFIED on IBISWorld's public FAQ | Up 2.1% from 2024, per that page. The full series is behind a paywall. "Businesses," not a guarantee of one building each. |
| US juice and smoothie bar businesses, 2026 | 5,975 | VERIFIED on IBISWorld's November 2026 public page | 2025 figure on an older IBIS page was 5,709. Use 5,975 as the newer page. |
| Smoothie and juice bar map listings, November 2026 | 17,164 | VERIFIED as SmoothieAtlas's count | Built from Overture Maps. Broader than IBIS's industry definition. |
| Utah restaurant locations, 2025 data on the NRA 2026 fact sheet | 6,415 | VERIFIED | Eating and drinking places. Not ice cream only. Sales in the state $13.6 billion on that sheet. The sheet's banner also shows $1.5 trillion, which reads as the national restaurant and foodservice figure on a state handout. This session did not open a separate national location table. |

**Conflict:** 5,975 IBIS smoothie businesses versus 17,164 map listings. IBIS is the tighter industry definition and the better beachhead count. SmoothieAtlas is useful as a high estimate of storefronts that look like juice or smoothie shops, including listings a directory would drop. Recommended beachhead for "specialty shops we might someday serve": **12,781 + 5,975 = 18,756 businesses**, and a sensitivity high end that swaps in 17,164 smoothie listings (12,781 + 17,164 = 29,945). Confidence: medium. Neither source is the Census Bureau table.

**NOT FOUND** this session: a primary count of all US restaurant locations opened from Census or from NRA's own national statistical abstract. Do not back into one from the $1.5 trillion banner.

## Cost to serve (the inputs the CSV uses)

**AI, ESTIMATE, confidence medium on the price list and low on tokens per invoice.** Anthropic's pricing page, December 7, 2026: Claude Haiku 5.5 is $0.10 per million input tokens and $0.50 per million output tokens for prompts up to 100,000 tokens. Above that, $0.50 and $2.50. Sonnet 5.5 is $2 and $10. Batch is half off, which this estimate does not take.

Worked month: 30 invoices, 2 pages, 2,000 input tokens and 400 output tokens per page.

- Input: 30 × 2 × 2,000 = 120,000 tokens = 0.12 million × $0.10 = $0.012
- Output: 30 × 2 × 400 = 24,000 tokens = 0.024 million × $0.50 = $0.012
- Haiku total about **$0.02**. Five retries and a Sonnet pass on the hard pages can move this toward **$1**. The sheet uses **$3** so the model is not flattered. Tokens do not decide the price.

**Hosting, ASSUMPTION.** `(25 + 1.50 × locations) / locations` dollars per shop per month. At 1 shop that is $26.50. At 50 shops it is $2.00. This is not a Render, AWS, or GitHub quote.

**Card fees, ASSUMPTION.** 3% + $0.30. At $149 that is $4.77. At $299 that is $9.27. Waived in the sheet when the price is $0.

**Human time, ASSUMPTION.** $40 an hour. Shop Rate steady state 1.5 hours. Operator Rate 4 hours. Onboarding 8 hours. These are the numbers to replace with the pilot log.

One-shop Shop Rate variable cost at 1.5 hours: $3 + $26.50 + $4.77 + $60 = **$94.27**. Contribution **$54.73**. Margin **37%**. Hour ceiling before contribution is zero: ($149 − $3 − $26.50 − $4.77) / $40 = **2.87 hours**.

## Added questions

**Q1. Is the Baskin average a fair stand-in for the pilot?** No. It is a franchise system with a median near $503,000 and a bottom quartile whose average is about $264,000. An independent Utah shop could be under that. **ASSUMPTION** until someone writes the shop's sales down. The price recommendation therefore has an escape hatch under about $200,000 in sales.

**Q2. Should we price off food-cost savings?** Not as the bill. The ceiling math says the share is smaller than the review. Use savings later as a result the shop measured, not as the meter.

**Q3. Does $196 a month of "technology" mean $149 is too high?** It means $149 has to replace something or return time the owner can feel. It does not mean the average is a price cap. The vendor lists show a paying segment above $196 for one module. Our first shop may be in the average, not in that segment. The free pilot weeks are how we find out.

**Q4. What US restaurant count would make $10M ordinary?** **NOT FOUND** here. Even a rough million locations would make $10M a small share. This file does not invent the million.

## So what for The Collective

Price against the published $249–$350 back-office lists, and against the fact that a small shop's measurable surplus may be a few thousand dollars a year. Charge a flat fee a person can understand. Spend the pilot measuring hours and the shop's own sales, not borrowing Baskin's average. The next research that would change the price is the pilot log, not another vendor homepage.
