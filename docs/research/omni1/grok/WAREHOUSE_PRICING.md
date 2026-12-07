# Warehouse and frozen-novelty pricing

**Purpose:** Say how we would charge a frozen-pop producer or cold warehouse, and whether a company spelled like "Zigfeild" can be identified from public sources.
**Status:** research. Not a quote. Not an offer anyone has permission to say aloud.
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high that we did not confirm Robbie's company. Medium on vendor list prices that were read from vendor pages. The facility prices are an opinion on top of estimates.
**Related documents:** `PRICING_RECOMMENDATION.md`, `pricing_model.csv`, `DECISIONS_FOR_HUMANS.md`, `docs/food_industry_operator.md`

## Robbie confirmed the name

Later the same day, Robbie said the company is **The Ziegenfelder Company**. The search notes under "Do not guess the company" stay as the record of what was public before he said the name. They are not a retraction. He believes it is based in Wheeling, West Virginia, with other plants. Public sources agree with that shape. This session still did not contact the company or the friend.

Use Ziegenfelder as the kind of buyer the Facility tier is for: a frozen-novelty manufacturer with plants, cold storage, wholesale shipments to retailers, and a payroll large enough that a per-worker fee would be a tax on the crew. The three-tier offer puts them on **Facility**, with a draft pilot in `PRICING_3_TIER_SYSTEM.md`. Do not say a dollar amount to them until James and Robbie accept that draft.

## Do not guess the company

Robbie described a popsicle company he calls "Zigfeild," spelling uncertain. Someone senior is interested through a friend. He thinks it is a production and warehouse or cold-storage operation, not a four-person scoop shop. This session searched public pages for Zigfeild, Zigfield, Ziegfeld, and Ziegenfelder, plus popsicle, paleta, and frozen pops, with Utah first. Nobody was contacted.

**We cannot confirm the company.** The spelling he used does not match a public Utah plant that this search found.

The closest public name is **The Ziegenfelder Company**, maker of Twin Pops and Budget Saver, not a Utah firm on the pages below. Treat the match as a hypothesis Robbie can confirm or kill. It is not an identification.

What those pages actually say:

- Newsweek, March 25, 2026: Twin Pops are made in Wheeling, West Virginia. Kevin Heller is quoted as president. The company is changing dye sources. A suggested retail price for a bag was expected to move from $3.78 to $3.99. That is a retail consumer product, sold through stores.
- The Intelligencer, July 8, 2022: Heller, then described as CEO, said the Wheeling plant at 87 18th Street runs 24 hours, about 200 people worked there, and the company had been bought by the Armstrong Group of Butler, Pennsylvania, in January of that year. Plants were named in Wheeling, Chino, California, and Denver, Colorado. Founded 1861, as that article states.
- Ziegenfelder's own contact page lists P.O. Box 6645 and 87 18th Street, Wheeling, WV 26003.
- A Twin Pops page dated July 2, 2024, in the byline, describes a bonus for about 150 Wheeling workers and about 200 people at the Colorado and California factories, and quotes a president and a CEO. Headcount in that piece and in the 2022 article do not match. Both are press accounts. Use them as "on the order of a few hundred people across plants," not as a current census.
- WTRF, July 20, 2026: Jason Davis, director of operations, describes a Wheeling floor around 50°F and a freezer room around 40°F, and "more than a million frozen treats" produced and shipped from Wheeling. The same station, May 14, 2026, quotes him saying the company will sell "more than 700 million cases" of pops to retailers between May and September. Those two figures cannot both be a careful count. **Recommended planning use: neither number.** The July "million treats" line is the less absurd of the two, and it is still one interview. The May "700 million cases" line is not a basis for SKU or pallet math.

Utah names that came up and do **not** fit a warehouse spelling of Zigfeild: Lick'd Gourmet Frozen Pops (a 2017 Salt Lake maker profile, then five employees), Kai Pops (a Spanish Fork food truck), Joy Pops (a Provo retail pop shop in a 2026 city guide). None is a multi-plant novelty manufacturer under Robbie's spelling.

**NOT FOUND:** a public company spelled Zigfeild, Zigfield, or Ziegfeld that makes popsicles in Utah. If the friend means Ziegenfelder, Robbie should say so before anyone writes a proposal with that name on it. If he means a different firm, we do not have it.

## How a frozen-novelty plant counts

This is standard practice for a frozen-food plant and a wholesale freezer, not a description of a visit. Label: industry practice, confidence medium. Their actual system is **NOT FOUND**.

- **Raw ingredients.** Fruit, sugar, dairy or water, stabilizers, sticks, bags, and cartons. Received against a purchase order. A lot number and a temperature check belong on the receipt. A melted or warm receipt is a quality hold, not "put it away and fix the paperwork later."
- **Packaging.** Often a large share of the SKU count: film, boxes, shippers. It is inventory even though it is not food.
- **Work in process.** Mix in a tank or a barrel is not a finished pop. A good count names the batch, the formula, and whether it has been frozen.
- **Finished goods.** SKU plus lot plus date. Wholesale customers order cases, not scoops. The unit that hits a pallet is usually a case or a shipper.
- **Freezer and cold storage.** Locations are rooms, racks, and pallet IDs, not "the back freezer" as one bin. A partial pallet still needs a location. Temperature is a condition of the count, not a separate hobby.
- **FEFO and lots.** First expired, first out. The count that matters for a recall is "which lots are still in which customers' freezers," which means the warehouse record has to survive the shipment. A cycle count that only says "about 40 pallets of red" cannot answer a recall.
- **Recalls.** The plant has to find the lot, stop it, and know what already shipped. That is a trace exercise. This note is not legal advice and not a claim that we are ready to run a recall.
- **Wholesale orders.** Inventory drops when an order ships, not when a cashier rings a cone. Returns of thawed product are a different bucket from good stock.
- **Cycle count versus full count.** A full wall-to-wall count stops the building. A cycle count checks a slice every day. Both need a person to sign the variance. A camera guess is not the signature.

A scoop shop's "on-hand tubs" sheet does not survive this list. That is why the Shop Rate is the wrong SKU for this buyer.

## What comparable software publishes

Read or retrieved December 7, 2026. Quote-only products are labeled that way. Directory prices are weaker than a vendor page.

| System | Published shape | Figure | Label |
|---|---|---|---|
| inFlow Inventory | Per plan, users included, locations included. Annual price on their 2026 pricing page. | Lite $99 a month, 2 users, 1 location. Core $299, 5 users, 5 locations. Pro $499. Max $699. They also show a manufacturing line; a November 9, 2026 inFlow blog says manufacturing starts at $199 a month or $169 on annual billing. | VERIFIED for the inventory tiers on inflowinventory.com. Manufacturing start price is from inFlow's own blog, so it is still theirs, one step removed from the pricing page. |
| SOS Inventory | Per plan plus a per-user add-on. | Companion $74.95, Plus $144.95, Pro $199.95 a month. Extra users $30 on the plan cards. A lower FAQ line on the same page says extra users are $25. | VERIFIED that the page shows both $30 and $25. **Conflict.** The plan cards are the stronger offer. Recommended figure if anyone cites SOS: $30 per extra user, and do not copy the meter. |
| Cin7 Core | Per plan, users and yearly sales orders capped. | Standard $349, Pro $599, Advanced $1,199 a month, as reported from Cin7's pricing page on November 8, 2026 by a comparison guide, and again in inFlow's November 9, 2026 blog. This session did not re-open cin7.com. | Secondary, two writeups agree. Confidence medium. |
| Fishbowl | Plans with included users. Manufacturing is a quote. | Inventory Essentials $229 a month with 2 users, Growth $429 with 5, Scale $729 with 10, billed annually, per the November 8, 2026 comparison. Advanced Manufacturing "from $675," quote, per inFlow's blog. | Secondary. |
| Katana | Free tier then a monthly core and add-ons. | Free up to 30 SKUs and unlimited users. Core from $299 a month. Traceability add-on $249 a month, in the inFlow blog. | Secondary for the paid tiers. The free-SKU cap is repeated in more than one writeup. |
| MRPeasy | Per user. | $49, $69, $99, $149 per user per month. | Secondary, November 2026 comparison. This is the per-worker pattern we should not copy. |
| Craftybase | Maker tool, not a warehouse. | Studio $49 a month, Indie $99, on Craftybase's own March 2026 article. | VERIFIED as their blog's price. Wrong segment for a plant. |
| Extensiv 3PL Warehouse Manager | Quote. Directories disagree. | Capterra lists a starting price of $599 per user per month. A November 30, 2026 warehouse-software roundup says Extensiv publishes no price and that directories range from about $99 to $500. | **Conflict.** Vendor silence is the fact. Directory numbers are not a price. Do not plan on $599. |
| Deposco | Quote. | No vendor price list found. A competitor's April 2026 comparison claims about $30k to $500k a year and a large implementation. That is an interested party's range. | NOT a planning price. Label: competitor marketing. |
| Aptean Food and Beverage ERP, including JustFood | Quote. | Aptean does not publish a number. ERP Research, via a December 2026 Odoo partner's FAQ, is cited at $100 to $225 per user per month and $50,000 to $400,000 to implement. Top10ERP lists JustFood at $300 per user per month. FeaturedCustomers lists an older-looking $300 per shared user and implementation from $95,000. | **Conflict.** All three are secondary. Stronger statement: quote-only, and the public guesses span roughly $100 to $300 per user plus a five-figure to six-figure implementation. We are not that product. |

**Recommended band to sit in:** a published facility fee above a small-manufacturer subscription (about $200 to $1,200 a month) and far below an Aptean implementation. Charge the building, not the badge.

## Our cost to serve one cold facility

**ESTIMATE.** Inputs are assumptions until a walkthrough times them. Rate is the same $40 an hour used for shops (BLS median $33.36 times 1.20).

Planning month for a "Start" facility:

- Reviewer time, 12 hours × $40 = **$480**. Cycle-count exceptions, lot questions, one statement a person on our side reads.
- Model calls, **$40**. About twenty times the shop invoice estimate, for more receipts and production batches. Still not the thing that sets the price.
- Hosting and file storage, **$50**. Assumption, not a cloud bill.
- Device support, **$40**. One hour of planning support, not a per-pair toll. Robbie decided on December 7, 2026 that glasses are not billed. Whatever pairs the plant uses are inside the Facility tier. We are not buying the hardware in this price. The $40 figure stays as a single support hour, not as a cap on pairs.
- Card fee, assumption 3% + $0.30 on $1,500 = **$45.30**.

Variable cost about **$655**. At **$1,500** the contribution is about **$845**, about **56%**. Hour ceiling before contribution is zero: ($1,500 − $45 − $40 − $50 − $40) / $40 = **33 hours**. If the first plant takes 40 hours of our time every month, this price is wrong.

Onboarding, assumed **80 hours** = $3,200 of that rate, plus travel we have not priced. A published **$8,000** one-time fee was the earlier list. **Superseded December 7, 2026 by Robbie:** Facility setup is waived, or billed at $40 an hour after a walkthrough and capped at $1,000. The $8,000 figure stays as the dated estimate of a heavy start, not as the offer. Confidence on the 80 hours: low. $3,200 is 2.1 months of the $1,500 fee.

A "Grow" month at 25 hours is $1,000 of labor. Other costs scale a little: model $80, hosting $80, support $80, card fee on $3,500 about $105. Variable about **$1,345**. Contribution on **$3,500** about **$2,155**, about **62%**. These rows are in `pricing_model.csv`.

## Facility tier

**OPINION, medium.** Do not sell the $149 Shop Rate to this buyer.

| Tier | Monthly, per facility | One-time onboarding | Volume the price assumes | Included |
|---|---|---|---|---|
| Facility Start | $1,500 | Waived, or up to $1,000 after a walkthrough. The $8,000 list is superseded. | Up to about 500 active SKUs, one cold building, up to about 1,000 shipments a month | Phones they bring, up to 5 scan devices, glasses they use (not a separate fee; the earlier $10 cap is superseded), 2 system connections. |
| Facility Grow | $3,500 | Same rule, cap $1,000. The $15,000 list is superseded. | A second building, or clearly more lots and shipments than Start | Same device rule. More of our hours. |
| Above Grow | Written quote | Written quote | Multi-plant, catch-weight, or a full ERP replacement | We say no rather than invent an Aptean price. |

Month to month after onboarding. The onboarding fee is the part that is paid for a project, and it should be invoiced as a project with a scope, not as a surprise. No annual lock-in in the recommendation. No per-user fee. No fee that falls if they lay people off.

**People-first test.** The pitch is that counters get their evenings back on the floor they already work, with a lot record a person signs. It is not "run the freezer with fewer people." A per-user price would tax the night shift for logging in. Facility Start fails that test if we later add seats. It passes if the bill stays on the building.

**Red team.** If the friend means Ziegenfelder, three plants and a few hundred people, $1,500 a month is a rounding error next to payroll and they may already have an ERP. We would be a count-and-trace layer, and we should say that in the first meeting. If we walk in selling "the system of record," we will lose to Aptean or to whatever they already run. If the friend means a small Utah copacker we failed to find, $1,500 may be too high and Start should drop toward $800 until we see their order volume. The volume bands are assumptions. A walkthrough that shows 5,000 SKUs or four freezers moves them to Grow or to a quote. What would change the recommendation: their actual pallet count and the name of the system they already use.

## How the tiers fit, and ARR

| Buyer | Price | ARR per buyer |
|---|---|---|
| One scoop shop, Shop Rate | $149 a month | $1,788 |
| One shop plus one extra glasses pair | $159 a month | $1,908. **Superseded.** Robbie dropped per-pair fees. A shop with extra glasses stays at $149. |
| One Facility Start | $1,500 a month | $18,000. Setup waived or at most $1,000. The old "$18,000 plus $8,000" line is superseded. |
| One Facility Grow | $3,500 a month | $42,000. Same setup rule. The old $15,000 onboarding line is superseded. |
| Three Start buildings, if they really have three plants | $4,500 a month | $54,000 |

The shop path to about $1M ARR is still about 559 Shop Rate locations. Facility Start reaches $1M ARR at **56 facilities** ($1,500 × 12 × 56 = $1,008,000). That is a sales motion we do not have. One popsicle company, even at three buildings, is a flagship, on the order of **$54,000 a year** at Start, not the $1M plan and not the $10M plan.

Use both tiers. Shops prove the count. A facility proves lots, pallets, and a signature. Do not average them into one price.

## Pilot conversation outline

**Draft for Robbie to adapt. Human review required. This is not a quote and it does not promise a price, a date, or a result.**

Do not say the company name unless he is sure. Do not mention Ziegenfelder unless he confirms that is who he means.

1. Thanks, and the friend's name only if the friend said that was all right.
2. We help food operations keep a count that a person can sign. We start with one building, not a rip-out of their current system.
3. We want to see, with them, how a lot moves from the dock to a pallet to a customer. We will not guess what is in the freezer from a photo.
4. The first step is a walkthrough of one cold room and one day's shipments. They choose what we are allowed to see. No cameras on people as a condition of the visit.
5. After that walkthrough we will send a written scope: one facility, what is included, what we will not replace, a one-time onboarding, and a monthly fee. Those numbers are not in this conversation. James and Robbie set them before they are spoken.
6. People stay. The work is less clipboard time, not a smaller crew.
7. Either of them can stop. Nothing is exclusive because of the introduction.

## Decisions

D-FAC-1 through D-FAC-3 are in `DECISIONS_FOR_HUMANS.md`. The blocking one is: confirm the company's name before any of this is said to them, and do not quote $1,500 until James and Robbie accept it.
