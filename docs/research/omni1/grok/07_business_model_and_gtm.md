# Track 7 — Business model and go-to-market (partial: pricing)

**Purpose:** Compare pricing models, design the offer and the first-shop pilot, and say how the price gets in front of a small shop. This is not a full go-to-market or fundraising plan.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** the model comparison is an opinion built on verified list prices and estimated costs. The pilot steps follow `docs/food_industry_operator.md`. Outreach was not sent.
**Related documents:** `02_market_and_money.md`, `PRICING_RECOMMENDATION.md`, `pricing_model.csv`, `DECISIONS_FOR_HUMANS.md`, `docs/food_industry_operator.md`, `docs/vision_and_problems.md`

Partial on purpose. Channels, a shoestring team, and funding are short. A full first-10-customers program, scripts we would actually send, and grant applications are not in this session. No one was contacted.

## Models compared

The repo already chose the shape of the offer. `docs/food_industry_operator.md` (November 30, 2026) says the customer pays for the outcome, glasses are optional, and the work is consulting plus software: a statement a human signs, then the same work next month. This file prices that. It does not replace it with a device sale.

| Model | Who uses it | What we learned | People-first result |
|---|---|---|---|
| Flat SaaS per location | MarginEdge $350, MarketMan from $249, WISK $249 plus setup, Square $0–$149, 7shifts from $0 | Independents are asked for a monthly number. Meters and setup fees are the parts that feel like tricks. | Passes if the number is published, cancelable, and not tied to headcount. Fails if a scan cap or a non-refundable year is buried. |
| Managed operator retainer | The same vendors sell onboarding and "we code the invoices with people" (MarginEdge says AI plus reviewers). Our repo says we run the process. | The margin lives or dies on hours. Model B in the CSV is this, at $299 and 4 hours. | Passes if the extra fee is extra human work, not a penalty. Fails if we are paid more only when the shop's payroll goes down. |
| Outcome or savings share | Intercom prices a slice of outcomes at $0.99. Restaurant vendors more often claim a percent saved and still charge a flat fee. | At ice-cream scale the 20% share in the worked examples is about $53 to $105 a month. That does not fund the review. | Fails the fairness test (unpredictable bill) and can fail the staff test if savings include labor. |
| Hardware bundle | Toast's $0 software is tied to hardware, processing, and a term. | The $0 is not the cost. Our own docs say the customer is not buying glasses. | Fails. It hides the price and makes a device the product. |
| Franchise-wide deal | Not priced on the pages opened. Nory's stories are multi-site and quote-only. | A later channel. The first buyer is one shop. | A chain price that is cheaper per site can be fair. A chain price that requires every franchisee to cut hours is not. Not designed here. |

**Recommendation, OPINION, medium.** Shop Rate $149. Operator Rate $299 when we do the close. No savings share. No hardware. Full people-first table, red teams, and copy are in `PRICING_RECOMMENDATION.md`.

## The offer

**Shop Rate, $149 per location per month.** Month to month. No setup fee. **Superseded on setup, December 7, 2026:** the working menu charges $500 once per Shop or small Operator location. This sentence is the earlier draft. No per-document charge up to 80 documents; past that, a conversation, not an automatic overage. Includes item list, invoice intake, a suggested count, and a monthly statement a person on our side reviews. Does not include tax filing, placing orders, or a labor plan.

**Operator Rate, $299 per location per month.** The Shop Rate plus a drafted monthly close: beginning, purchases, waste, sold-or-used, ending, gap written down. Same cancel terms.

**What the shop must provide.** The list in `docs/food_industry_operator.md`: items, where they live, a count a person says is right, and the records they already have (invoices, a POS export, or a spreadsheet). Read-only first.

**Guaranteed outcomes.** None. There is no measured baseline at the pilot shop. A guarantee of food-cost points or hours would be an invention. The promise we can make is procedural: we will show the math, we will not change a number without a person, and we will say when the statement does not balance.

**Case study we need, later.** Minutes the shop spent, minutes we spent, and one signed statement. Not a percent. Not a quote until the shop agrees to be named. That consent was **NOT FOUND**.

## Pilot

Eight weeks at $0 for the first Utah ice cream shop, then the Shop Rate, with the small-shop escape hatch in D-PRICE-2. Steps are in `PRICING_RECOMMENDATION.md`. This serves the "next statement" in the food-industry note: the price is what we ask after that statement exists, not a substitute for doing it.

**What would make the pilot a bad pricing test.** Doing the work for free and never asking for the $149. The free weeks are there to log time. The paid month is the willingness test. Skipping the ask leaves us with a hobby.

## First customers and objections

The first customer is already identified internally as one Utah shop. The next profile is a smoothie or juice shop, because the mission names that sequence and because IBIS counts a few thousand of those businesses, not because a franchise deal is ready. This session did not build a list of ten names and did not contact anyone.

Objections a human can expect, and draft answers. These are not scripts that were sent.

| Objection | Draft answer |
|---|---|
| "I already have Square." | Keep it. This does not replace the register. It reads what you already keep, if you want that connection later. The first month can be invoices and a count. |
| "$149 is another bill." | It is $149, it is on the page, and you can stop at the end of a month. If the shop is very small we should say so before the bill starts, not after. |
| "Will this let me run with fewer people?" | No. The point is the manager's time back on the floor with the customers they already have. We do not price a headcount cut. |
| "What if the number is wrong?" | Then it is not final. The statement shows the gap. A person signs what they believe. We do not promise the gap will be zero. |
| "I don't want a contract." | Month to month. No annual prepay in this recommendation. |

## Channels, only as they touch price

- The first shop is a direct relationship. No marketplace fee, so the $149 does not have to be grossed up for a partner cut. **ASSUMPTION** that the pilot has no referrer.
- Accountants and bookkeepers are a later channel because the statement is something they can hold. A revenue share with them would change the price. Not designed. Decision if someone proposes it: D-PRICE-4.
- A Toast pass-through like MarginEdge's 10% would have to be shown on our page if we ever caused it. We do not have that integration. Do not wholesale a Toast fee into the $149 until it exists.
- POS app marketplaces often take a cut. **NOT FOUND** this session: Square's or Toast's current marketplace revenue share. Do not set the price as if the cut were zero once a marketplace is the channel.

## Shoestring cost

The CSV already prices the reviewer. Beyond that, a shoestring year is founders plus the hosting assumption.

- If review stays at 1.5 hours, one person at about 140 hours a month covers on the order of 90 shops. Hiring that person at the $40 rate is already inside the contribution math. It is not a second cost.
- Cash that is not in the per-shop math: a founder draw, insurance, an accountant, and any software we subscribe to ourselves. **NOT FOUND:** those quotes. One extra $80,000 cash salary needs on the order of 80 shops once reviewer time is already paid, using the 50-shop contribution of about $79 a month. That is an estimate, and it breaks if hours run long.
- Do not hire against $10M. The beachhead math says $1M is a few hundred shops and $10M is a different market.

## Funding

**Partial. OPINION, low, because this was not the research pass.** The price works as a bootstrap if the pilot proves the hours. A savings-share story is a weaker fundraising story than a flat fee with a signed statement, because the share is small and hard to audit. Grants and SBIR were **NOT FOUND** in a serious search this session. A human who wants that list should treat it as the next funding task, not as a reason to delay the pilot price.

## Added questions

**Q1. Do we ever offer annual prepay?** Recommendation: not in the first year. If later, only without an early-termination penalty. MarginEdge shows the alternative and also shows why shops resent it.

**Q2. Who pays inside a franchise, the franchisee or the brand?** **NOT FOUND** as a rule we can rely on. Default: the operator who signs the statement is the one who can cancel. A brand-wide invoice is a different product. Do not give a franchisee a bill they cannot cancel because the franchisor signed.

**Q3. Is the free pilot a gift or a test?** It is a test. Eight weeks, a log, then a real price. A standing free tier would train us to skip the human review or to make the money somewhere less honest.

**Q4. Should the Operator Rate exist on day one?** Only if the first shop wants us to draft the close and we can see the hours. Otherwise sell the Shop Rate and do not invent a second SKU in the pilot conversation.

## So what for The Collective

Put $149 and $299 on a page James and Robbie are willing to say out loud, with cancel terms in the same breath. Use the first shop to time the work. Do not send a pricing page, a cold email, or a grant application from this research. The copy in the recommendation file stays a draft until they accept the numbers.
