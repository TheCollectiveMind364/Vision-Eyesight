# Track 3 — Competitive teardown, pricing-focused

**Title:** Competitor pricing matrix for The Collective's food inventory operator  
**Purpose:** Compare how real alternatives charge, so a 3-tier offer (shop, multi-site, warehouse and manufacturer) is grounded in public prices.  
**Status:** research  
**Contributor:** Grok  
**Date:** 2026-12-07  
**Round:** omni1

**Working menu, later the same day.** `PRICING_3_TIER_SYSTEM.md` is the offer this consolidation uses: Shop $149 per location ($249 still open), Operator $299 per location, Facility $1,500 or $3,500. The $199-from-the-fourth and $1,000-second-facility figures below are this paper's opinion. They are kept. They are not a second price list.  
**Confidence summary:** High on vendor pages fetched this session (MarginEdge, MarketMan dollars, WISK, Square, Zoho, Sortly, inFlow, Cin7 Core, Fishbowl, ShipHero, Business Central, and others listed VERIFIED in the CSV). Medium where a vendor page and a directory disagree (Restaurant365, BevSpot's unit, Odoo geo-pricing). Low on food-ERP "per user" ranges from research blogs; those ranges conflict and are not planning numbers.  
**Related documents:** `competitors.csv` (the matrix), `SOURCES_competitors.md`, `docs/food_industry_operator.md`, `docs/manufacturing_distribution_ai_hub.md`, `docs/vision_and_problems.md`, `DECISIONS_FOR_HUMANS.md`

This file is research. It is not a price list The Collective has approved, and it is not a claim that any integration works.

## Top findings

1. **VERIFIED, high.** A single US restaurant that wants invoices, recipes, and inventory from a specialist is quoted in public at about **$195 to $350 per location per month** before setup. Orderly is $195 per site plus a $500 activation fee. MarketMan's Starter card is $249/month. WISK is $249 for food or beverage alone and $399 for both, plus a $750 to $1,250 setup. MarginEdge is $350 per location per month, or $315 if the year is paid up front. Yellow Dog's single-restaurant plan is $295 a month on a **two-year** contract, with implementation included.

2. **VERIFIED, medium.** The full restaurant back office (accounting plus inventory plus scheduling) is a step up, and the public numbers disagree. Restaurant365's own finance page lists a Professional bundle at **$489 per location per month billed annually, or $539 billed quarterly**. G2, updated 28 July 2026, still lists Essential $499 and Professional $749. The dedicated Restaurant365 pricing page publishes no dollars. Recommended planning figure for that named bundle: **$489 / $539**. Do not average it with G2. Confidence is medium because other R365 packages exist and the pricing page withholds them.

3. **VERIFIED, high.** POS software for a small shop is much cheaper than food-cost software, and it usually does not include the food-cost job. Square is **$0 / $49 / $149 per location per month**. Toast's Point of Sale starts at **$69/month** (Starter Kit $0, paid through processing). Lightspeed lists **69 / 189 / 399 USD**. TouchBistro starts at **$69/month** and says inventory is an extra-cost add-on whose price is not published. The one POS-attached inventory price we could verify is Toast's xtraCHEF: **Essentials $179** (invoices, no inventory) and **Pro $279** per location per month, and it requires Toast.

4. **VERIFIED, high.** Small-business inventory that is not built for restaurants is either very cheap and capped, or it jumps into the same hundreds as a restaurant tool once it is real. Zoho Inventory's USD page is **$0, then $29 / $79 / $129 / $249 per organization per month** billed annually, metered by orders. Sortly's renewal prices are **$49 / $149 / $299** (the $24 / $74 / $149 figures are a first-year annual discount). SOS Inventory is **$74.95 / $144.95 / $199.95**. inFlow's annual-billed rates are **$99 / $299 / $499 / $699**. Cin7 Core is **$349 / $599 / $1,199**. Fishbowl inventory is **$229 / $429 / $729** per month billed annually, and the $729 Scale plan is the one that names food lot traceability. QuickBooks inventory starts at **Plus, $140/month** after a 3-month intro, not at the $38 plan.

5. **VERIFIED, high.** Per-user manufacturing software for a small plant is published and understandable. MRPeasy is **$49 / $69 / $99 / $149 per user per month**. A five-person Professional subscription is $345 a month. Dynamics 365 Business Central is **$80 Essentials or $110 Premium per user per month**, paid yearly, and manufacturing is Premium only. Odoo's US list, from Odoo's own dollar pricing page (this session's direct fetch was geo-routed to Canadian dollars), is about **$31.10 per user per month** on Standard after a first-year $24.90 rate. These are licenses. They are not a person who signs an inventory statement.

6. **VERIFIED, high for the floor; NOT FOUND above it.** Warehouse software that publishes a price starts high and then meters volume. ShipHero Core is **$15,000 per year** for 25,000 DTC shipments, unlimited users and warehouses, plus onboarding **typically from about $5,000**, then **$0.24 per extra shipment**. Logiwa, Extensiv, and Infoplus explain their model and publish **no dollars**. Food-plant ERPs (Aptean / JustFood, Deacom, BatchMaster, Sage X3, Infor, NetSuite, Wherefour) are **quote-only**. Third-party per-user ranges for those ERPs **conflict, sometimes by 10x** (BatchMaster is cited both at $70–$150 and at $1,250 per user per month). Those ranges are not planning numbers.

7. **OPINION, medium, built on findings 1–6.** The open slot is not another robot or another ERP. It is a **published, people-approved inventory service** with three shapes: one shop under or at the $249–$350 cluster, a multi-site price that steps down in public instead of "call us," and a **per-facility** price for a plant that already has an ERP. No public Meta Ray-Ban inventory product with a price was found. Waste cameras (Winnow, Leanpath, Orbisk) and shelf robots (Simbe) are adjacent, quote-only or priced on old secondary figures, and they do not produce a signed stock statement.

Honest count: **81 competitors and adjacent products** are in `competitors.csv`. **32** have a vendor-published dollar amount labeled VERIFIED. About **20** are real products whose price was not published (NOT FOUND). The rest are estimates, including conflicting ones we refuse to collapse into one number. One hundred names was the ask. Stopping at 81 is deliberate: Manhattan, Blue Yonder, Körber, Vuzix, RealWear, TeamViewer Frontline, Scandit, Afresh, BILL, Melio, Xero, Epicor, Plex, and QAD were not given rows because this session did not retrieve a page for them. Naming them without a source would have been padding.

## What this is measuring

`docs/food_industry_operator.md` (30 November 2026) says the customer pays for an outcome: inventory that matches the shop, tied to purchases, waste, and sales, with a statement a human can stand behind. Glasses are optional. `docs/manufacturing_distribution_ai_hub.md` is a separate concept for a plant and a distribution center. The matrix therefore covers restaurant back office, POS, generic inventory, food ERP, warehouse systems, and vision counting. A POS at $69 and Aptean at "contact sales" are not the same product. Bands below are split on purpose.

## Segment summaries

### Restaurant inventory and back office

This is the direct set: MarginEdge, MarketMan, WISK, Restaurant365, xtraCHEF, Orderly, BevSpot, meez, Yellow Dog, ReciPal, Optimum Control (secondary), plus quote-only Craftable, Apicbase, Nory, Supy (a $250 "from" figure is only a secondary), Crunchtime, Galley, SynergySuite, BlueCart, BinWise, and Partender (the live figures conflict).

What they sell is some mix of invoice capture, recipes, counts, theoretical versus actual food cost, and ordering. MarginEdge is the clearest "one price, unlimited invoices" offer, and it says so. MarketMan and WISK meter AI invoice scans and, at WISK, SKUs and users. Orderly is month-to-month and then sells food and bar as $110 add-ons, so the comparable full-site price is $415 plus $500 setup, not $195.

meez is the cheap recipe tool ($19 to $199 a month for the account) and only becomes a multi-site cost system with per-location add-ons around $60 to $199. ReciPal's inventory plan starts at $41 to $50 and is aimed at small producers, not a dining room. BevSpot publishes $948 and $1,428 **per year** for Starter and Standard. Whether that is per location, and whether the Pro tile's $249 is per year or per month, is not clean on the page. See the conflict note below.

7shifts is in the file as labor, not inventory. A shop that buys both a $350 inventory tool and 7shifts Pro at $79.99 per location is already near $430 before payroll's per-employee fee. That is the stack a "back-office operator" is really competing with.

### POS suites

Square, Toast, Lightspeed, TouchBistro, and SpotOn publish software prices. Clover publishes the contract behavior (non-cancelable subscription) and hides restaurant bundle dollars behind a business-type picker; a 2026 secondary index supplies bundle estimates. Loyverse, Shopify POS, Rezku, HungerRush, and SumUp are in the file as estimates from that index or from WHICHpos (20 October 2026). Revel is recorded as no longer sold to new merchants, per WHICHpos, not per a Revel page. Upserve is a legacy brand inside Lightspeed, not a separate rate card.

Entry software clusters at **$0 or about $69 per month**. The median paid entry in Hack'celeration's 2026 index of 13 systems is $69, which matches Toast, Lightspeed Starter, and TouchBistro. Card processing, hardware, and per-station or per-screen fees (SpotOn $55 **per station**, Lightspeed KDS $30 per screen, Square KDS cited by that index at $30 or $20 per device) dominate the invoice. None of the verified POS pages include a full invoice-to-recipe-to-statement workflow in the entry price. TouchBistro says inventory costs extra and does not say how much.

### Invoice and AP automation

MarginEdge, xtraCHEF Essentials, MarketMan's scan caps, and Orderly are the restaurant AP prices we actually retrieved. Standalone AP products (BILL, Melio, Tipalti, Stampli, Ramp) were not given rows: this session's search did not return their pricing-page text, and a search-tool summary is not a source. **NOT FOUND** for those rate cards. The restaurant pattern that matters: MarginEdge's unlimited US bill pay inside $350, versus MarketMan's 50 scans a month on the $249 plan and WISK's 75 AI invoices a month on the single-venue plan.

### Small-business inventory

inFlow, Zoho, Sortly, Cin7 Core and Omni, SOS, QuickBooks, Unleashed, and Finale are the sourced set. They fit a shop that thinks in SKUs, purchase orders, and warehouses. They do not, on the pricing pages, promise theoretical food cost from a recipe and a POS check. Cin7 Omni is quote-only. Finale starts at $499 and $799 and talks about 12- to 36-month terms. Unleashed's $399 Core price excludes users beyond the included set, order-volume upgrades ($70 to $490), a support plan ($99 or $239 a month), and onboarding ($449 to $5,549).

### Food manufacturing ERP and MRP

Published and usable: Fishbowl Advanced Manufacturing **from $675/month**, Fishbowl Scale **$729/month** for lot-traced inventory without manufacturing, MRPeasy **per user**, Business Central **per user**, Odoo **per user**, Stocksmith **$20 to $349** by order-line volume (the old Craftybase pricing URL now shows Stocksmith), Katana **free under 30 SKUs and then a custom annual contract**. Katana's old self-serve prices ($179, $299, and similar) were gone from its page by November 2026; a directory's "$1,500 Advantage" is not Katana's page.

Quote-only, with research estimates that conflict: Aptean Food & Beverage ERP / JustFood, Deacom (five concurrent users minimum), BatchMaster, Sage X3, NetSuite, SYSPRO, Infor CloudSuite Food & Beverage, ProcessPro, WinMan, VAI S2K, entrée, Produce Pro, SAP Business One. Acumatica is the exception a secondary (Morsa, 25 October 2026, citing Acumatica's own pages) describes as **unlimited users, APEX Manufacturing from under $2,185 a month, implementation included**. That figure was not re-fetched here. Label it ESTIMATE, confidence medium.

Wherefour is the small food-plant product that says, in a secondary's reading of its pricing page, that it will not publish a list and that it does not require a long-term contract.

### WMS and cold storage

ShipHero is the published WMS. It is built for ecommerce shipments, not for a freezer plant, and it is honest about the meter. Logiwa is volume-priced and unpublished. Extensiv's pricing URL was a 404 as of 22 September 2026 (wmscost.com) and 16 August 2026 (Warebin). Infoplus had no pricing page on 16 August 2026. BFC Software is a food-distribution warehouse layer (catch weight, multi-temperature) with no public price (Morsa, 25 October 2026). Cold-storage specialists such as Datex were **not retrieved** this session.

### AI, computer vision, and glasses

Winnow, Leanpath, and Orbisk quote per site and bundle a scale or camera. No dollar was published in the 10 October 2026 comparison that cites their docs. Simbe sells a shelf-scanning robot as a service; a **2020** interview cited $2,000 to $4,000 per store per month. That number is old. Focal Systems is inside Walmart, not a cafe catalog. Grabango's 2024 wind-down is a secondary claim and should be confirmed before it is said in public. A SaaS directory's "$219/month" for Dexory is **rejected** as not credible for an autonomous warehouse scanner.

**NOT FOUND:** a priced inventory product that runs on Ray-Ban Meta glasses. Enterprise glasses vendors (Vuzix, RealWear, TeamViewer Frontline) were not priced this session. `docs/food_industry_operator.md` already says The Collective is not a headset company. This pricing pass agrees: that market does not publish a shop-sized price, and it is a different buyer.

## How common each pricing model is

Counted on the 81-row matrix, using the `pricing_model` field:

| Model | Rows | Share |
|---|---:|---:|
| Quote-only / contact sales | 32 | 40% |
| Tiered subscription | 19 | 23% |
| Per location | 10 | 12% |
| Hybrid (starting price, then a quote or a meter) | 5 | 6% |
| Hardware plus subscription | 5 | 6% |
| Per user | 3 | 4% |
| Freemium | 2 | 2% |
| Flat fee | 2 | 2% |
| Per order or shipment | 2 | 2% |
| Per terminal | 1 | 1% |

The field under-counts "per location," because MarketMan, WISK, BevSpot, and 7shifts are filed as tiered even though the bill grows by site or outlet. Read with the notes:

- **Per location** is the default language of restaurant inventory and of Square, Toast's add-on, and 7shifts. About half of the restaurant rows that publish a number use it.
- **Per property or per band of outlets** is rarer and more honest for hotels. WISK is the clear example: one property with 2–3 outlets is $499 or $799 a month for the whole property, not $249 times three.
- **Per user** is the default of generic ERP and MRP (Odoo, MRPeasy, Business Central) and a hidden extra on otherwise "flat" inventory tools (inFlow $29, Unleashed $69 or $89, SOS $25 or $30, Zoho $7.50).
- **Per order, per shipment, or per SKU** is how Zoho, Cin7, Unleashed, Stocksmith, Katana's free cap, Sortly, and ShipHero keep the sticker low.
- **Per terminal** showed up once, at SpotOn. A three-station cafe on Essentials is $165 a month in software before hardware.
- **Quote-only** is the majority pattern once the buyer is a chain, a WMS, or a food plant. Publishing a price is a small-customer strategy. Hiding it is an enterprise strategy.

## Price bands by segment and size

Figures are monthly unless noted. "Published" means a vendor page this session or a vendor page quoted in the CSV as VERIFIED. Estimates are marked.

### One shop (ice cream, smoothie, cafe, one restaurant)

| Job | Published band | Examples |
|---|---|---|
| POS software only | $0 to $69, sometimes $149 | Square $0/$49/$149; Toast from $0 or $69; Lightspeed 69 USD; TouchBistro from $69 |
| Recipes and basic costing | $19 to $199 per account | meez. ReciPal inventory $41–$50. Optimum Control estimated from $25 (secondary) |
| Beverage counts | about $79 to $249 per month equivalent | BevSpot Starter $948/year (unit not explicit). WISK beverage $249. Partender's page is too conflicted to place ($165–$399 appears) |
| Food inventory, invoices, recipes | **$195 to $350 per location** | Orderly $195; MarketMan $249; WISK food $249 or F&B $399; Yellow Dog $295 on 2 years; MarginEdge $350; xtraCHEF Pro $279 if already on Toast |
| Full accounting plus inventory plus scheduling | **$489 to $539 per location**, or higher if G2 is right | Restaurant365 Professional |
| Generic inventory, not recipes | $0 to $200, then a cliff | Zoho from $29; Sortly from $49 at renewal; SOS from $75; QuickBooks Plus $140; inFlow Lite $99 annual-billed |

A shop that only needs "what is in the freezer" can stay under $100. A shop that wants invoices and food cost is being asked for **about $200 to $350 a month** by the companies that print a price.

### Several sites

The per-location tools multiply. Two MarketMan Starter locations are $498 at list if the per-location reading is right. Two MarginEdge locations are $700. WISK does **not** multiply the same way inside one property: 2–3 outlets are $499 (one module) or $799 (food and beverage) for the property. Separate street addresses are pushed to enterprise and a quote.

SynergySuite says it is per location per month, requires at least three modules, and says customers usually have **20 or more locations**. The dollars are not published. Supy, Nory, Craftable, Apicbase, and Crunchtime are quotes. Apicbase's Growth card is described as starting at five outlets. Restaurant365 tells franchisees that the brand may already have a price, and does not print it.

There is no verified public volume discount schedule for MarginEdge or MarketMan. Both say groups can get a tailored price. The discount exists. The schedule does not.

### A warehouse or a food plant

| Shape | What is published | What a plant should not assume |
|---|---|---|
| Small maker beside QuickBooks | Fishbowl from $675 manufacturing or $729 lot-traced inventory; SOS Pro $199.95; MRPeasy $49–$149/user | That this replaces recall, catch weight, and co-packer workflows |
| Mid-market ERP with a sticker | Business Central $110/user for manufacturing; Acumatica APEX manufacturing **from under $2,185/month** (ESTIMATE, 25 Oct 2026 secondary, unlimited users, implementation included) | That the food modules are inside that sticker |
| Food ERP the industry actually sells to plants | Quote only | Any single per-user number. The blogs disagree |
| Ecommerce WMS | ShipHero from $15,000/year plus $0.24/shipment and about $5,000 onboarding | That a frozen plant is billed like a DTC brand |
| Vision counting | Quote, or a 2020 robot range | That a pair of glasses has a market price |

## Per location, per facility, per user

**Per location** is what restaurant buyers are trained to expect. MarginEdge states it. xtraCHEF states it. Orderly states it. 7shifts states it. Square states it. MarketMan's dollars are verified and the unit is supported by MarketMan's own comparison copy and by a 22 November 2026 trade write-up, but the plan cards fetched today do not say the words "per location." Plan as per location, and ask MarketMan to write it on the order form.

**Per facility or per property** is less common and fits a plant, a commissary, or a hotel better than a row of cafes. WISK's outlet bands, MarketMan's commissary add-on (**$499 or $749 a month**, flat, not per cafe), ShipHero's "unlimited warehouses," and Acumatica's package price are the examples. A frozen-novelty plant has one facility and many users. A per-user price punishes putting the system on the floor. A per-location restaurant price ignores the plant.

**Per user** is how Microsoft, Odoo, and MRPeasy get to a big number without sounding big. Fifteen Business Central Premium users are $1,650 a month in licenses before a food add-on. Fifteen MRPeasy Enterprise users are not 15 times $99, because after ten users the next block of ten is $79 total. That bulk rule is unusual and worth copying if we ever charge per seat. Most restaurant tools brag that users are unlimited (Orderly, BevSpot Starter, Yellow Dog, SynergySuite, ShipHero). Unlimited users is a selling point. Metering invoices, SKUs, orders, or locations is how they still get paid.

## Cheapest and most expensive

**Cheapest real options a shop might already have**

- Square Free at $0 per location, with basic item counts, not recipes. VERIFIED.
- Zoho Inventory free tier (50 orders, 1 user) and Standard at $29 per organization. VERIFIED on the USD page.
- Sortly free (100 items) and a first-year promo at $24 that renews at $49. VERIFIED.
- Katana free up to 30 SKUs, then a custom contract. VERIFIED.
- Odoo One App Free. VERIFIED as a concept; the US paid price is on a different locale page than the one this browser was served.
- meez Starter at $19 a month billed annually. VERIFIED. This is the cheapest **recipe** product, not a full inventory operator.
- BevSpot Starter at $948 a year, if that tile is the real annual price. VERIFIED dollars, medium confidence on scope.

**Most expensive published stickers in this file**

- ShipHero has no ceiling: $15,000 a year is the start, then per shipment. A busy 3PL is far above any restaurant tool. VERIFIED.
- Cin7 Core Advanced at $1,199 a month before extra orders and users. VERIFIED.
- Unleashed fully loaded (Pro $729, plus CRM from $450, plus support, plus order packs) can pass $1,500 a month without being an ERP. VERIFIED pieces.
- Business Central at $110 per user scales without a change in the sticker. Thirty Premium users are $3,300 a month in licenses. VERIFIED arithmetic on a verified rate.
- Restaurant365 at $489 to $539 **per location** becomes the expensive restaurant stack as soon as there are several sites, and payroll is still extra. VERIFIED for that one bundle.
- Acumatica's manufacturing package from under $2,185 a month is the highest **facility-like** published starting price we recorded, and it is one step removed (secondary, 25 October 2026). ESTIMATE.
- Food ERP implementation stories of $15,000 to $750,000 are estimates, they conflict, and they are not used as a band.

## Hidden fees and lock-in to avoid

These are patterns on vendor pages, not a claim that every vendor does all of them.

1. **The integration tax.** MarginEdge's FAQ: Toast charges 10% of the MarginEdge subscription per location, passed through, plus Toast's own Restaurant Management Suite at **$50 per location per month** if you want the API. A $350 tool becomes $435 before tax for a Toast shop that does not already pay the suite. VERIFIED.
2. **Annual prepay that does not come back.** MarginEdge's annual plan is a 10% discount and is **non-refundable** if you leave early. VERIFIED.
3. **"Monthly" that is still a year.** Benvo's 4 November 2026 reading of MarketMan's subscription agreement says monthly billing has a **12-month minimum** and renews unless notice is given 60 days out. ESTIMATE until that agreement is re-read. Do not copy it.
4. **Two-year POS bargains.** Yellow Dog's $295 plan is a two-year contract. SpotOn's $0-per-station plan has a two-year term and a higher card rate. Clover's own FAQ says subscriptions are **non-cancelable and not refundable**. VERIFIED for each of those statements.
5. **Setup that is larger than a month or two of software.** WISK publishes $750 to $9,500. inFlow requires **$499** onboarding on Core and above. Unleashed's full onboarding is **$5,549**, and support is a separate monthly plan. ShipHero onboarding starts around **$5,000**. Fishbowl requires an implementation package and does not print the price. MarginEdge's package dollars are a secondary reading of a PDF ($500 / $750 / $2,000 plus $250 per extra site).
6. **Caps that force an upgrade.** MarketMan Starter: 50 AI invoice scans and one EDI connection. WISK single venue: 1,000 SKUs, 75 AI invoices, 5 users. Zoho and Cin7 and Unleashed meter orders. Sortly meters unique items. Katana's free plan stops at 30 SKUs. A smoothie shop with a short menu may never hit these. A manufacturer will.
7. **First-year prices that are not the renewal.** Sortly's 50% discount is the first year only. Odoo's lower per-user rate is 12 months and, on the sources read, applies to the users ordered at the start. QuickBooks' $42 and $102 figures are three months, then $140 and $340. Katana removed the self-serve paid tier entirely in late 2026, so an old quote is not a renewal.
8. **Add-ons that are the actual product.** Orderly food ops and bar ops. MarginEdge's scale ($150) and SmartPrep ($95). meez's extra locations. Lightspeed's KDS. TouchBistro's unpublished inventory module. xtraCHEF on top of Toast. 7shifts payroll at $6 per employee paid. If the homepage price does not include invoices **and** recipes **and** counts, it is not comparable to MarginEdge's $350.
9. **Hardware that is rented forever.** Clover, HungerRush's estimated all-in lease, Orbisk's included camera, Winnow's scale, Simbe's robot, ShipHero's light carts at $95 to $295 per kit per month. Glasses should stay optional. The repo already says the customer pays for the outcome, not the device. The market's hardware bundles are how lock-in is built.
10. **Geo-pricing.** Zoho and Odoo changed currency based on where the page was opened. Elgrith saw Zoho in rupees in October 2026. This session saw Zoho in USD and Odoo in Canadian dollars, while Odoo's Spanish locale page showed US dollars. A price scraped from the wrong country is a false comparison.

**Practices worth keeping, because buyers can check them:** WISK prints the setup fee and the SKU cap. MarginEdge prints one number and says invoices are unlimited. Orderly is month-to-month and says so. ShipHero caps renewal increases at 10% and says so. MRPeasy says implementation is optional and prices the optional hours. Square lets you pause. Those are the opposite of a quote-only ERP.

## White space for a people-first 3-tier offer

The market is crowded at "software that stores a count." It is thin at "a person, assisted by software, who will sign a statement and come back next month," which is the offer in `docs/food_industry_operator.md`.

**Shop.** The printed specialist prices sit at $195–$350 per location. Below that, the buyer is in POS item counts, meez, or a spreadsheet. Above that, they are in Restaurant365 or a quote. Nobody in the verified set sells the human signature as the product. Waste-vision companies sell a device. POS companies sell card processing.

**Multi-site.** Published prices either multiply forever (MarginEdge, and MarketMan if per location) or disappear into a sales call (Nory, Craftable, Supy, Crunchtime, SynergySuite). WISK's bands are the only clear published step-down, and they are designed for outlets under one roof, not for five ice cream shops on five streets. A printed schedule — full price for the first sites, a lower price after that, still per location — is a gap.

**Warehouse and manufacturer.** The choice on paper is a per-user ERP, a $675–$729 Fishbowl starting point, a ~$2,185 Acumatica-style package (if that secondary is still true), or a food ERP quote with an implementation story that can be $50,000 or $400,000 depending on which blog you believe. There is no published **"one plant, inventory statements, human approval, your ERP stays"** price. That is the gap next to `docs/manufacturing_distribution_ai_hub.md`. It is not a gap for replacing Aptean.

Glasses and phone counting are not priced by this market as a line item, except for scales, scanners, and robots. That supports keeping capture hardware out of the sticker.

## So what for The Collective

These are recommendations. They are **OPINION**. Confidence is medium. They are not approved prices. James and Robbie decide. The red team is under each tier.

### Tier 1 — one shop

**Recommend a published $249 per location per month, month-to-month, with a $500 one-time setup, and an annual option at $225 per month paid yearly ($2,700).**

Why $249: it is the number MarketMan and WISK already taught the market for a single food or beverage inventory subscription. It is under MarginEdge's $350, so the comparison is easy, and it is not so far under it that it looks like a toy next to meez at $19. The $500 setup matches Orderly's published activation fee and is smaller than WISK's $750–$1,250. Month-to-month is the contrast with Yellow Dog's two years, Clover's non-cancelable lease, and the reported MarketMan annual minimum.

What has to be inside $249 for the comparison to be fair: invoice capture for a normal shop volume (state the cap; do not pretend to be unlimited unless you mean it), recipes, a count by phone or glasses, and **one human-approved inventory statement a month**. If the human is not in the price, this is software and it should be closer to Orderly's $195, not $249.

**Red team.** A skeptical owner will say Square is free and QuickBooks Plus is $140, and both already exist. $249 only wins if the statement is actually produced without the owner becoming the bookkeeper. A skeptical investor will say $249 cannot fund a human. Rough math, labeled **ASSUMPTION**: if a prepared statement takes two hours of a person at a loaded $40 an hour, that is $80, leaving $169 for software, support, and margin before setup is amortized. That works for a tight scope and breaks if onboarding is a six-week Fishbowl-style project. Evidence that would change this: the Utah pilot's actual hours per statement. If it is eight hours, the price is $349 (MarginEdge's neighborhood) or the scope is wrong.

### Tier 2 — multi-site

**Recommend $249 per location per month for the first three locations, then $199 from the fourth, published, same $500 setup for the first site and $250 for each added site.**

Why: two to ten sites is where per-location math gets loud ($249 × 8 = $1,992) and where competitors either keep multiplying or go silent. A printed step-down is the WISK lesson applied to separate street addresses. Staying under $350 even at list, and under Restaurant365's $489, keeps the product from being mistaken for a new accounting system. Do not include payroll. 7shifts already sells that from $40 to $150 per location, and bundling it would force a different price and a different liability.

**Red team.** Groups of 20-plus are who SynergySuite and Crunchtime are built for, and they will still demand a quote, a security review, and a brand-wide price. A published step-down may be refused by a franchisor that wants one number in the FDD. Evidence that would change this: the first three multi-site conversations all asking for a single enterprise price, or a franchise agreement that forbids the franchisee from picking the tool. Also, if location 4 is a commissary rather than a shop, it should jump to Tier 3, not get the $199 cafe rate. MarketMan already charges $499–$749 for a commissary, flat.

### Tier 3 — warehouse and manufacturer

**Recommend $1,500 per facility per month for one plant or one distribution center, published, sitting beside the ERP the company already runs. A second facility at $1,000. Not per user. Not per shipment. Implementation quoted separately and capped in the proposal, because this market's implementation quotes are where the surprises are.**

Why $1,500: it is above Fishbowl's published $675–$729 starting prices (those are software the plant's own team runs) and below the only facility-like ERP sticker we recorded, Acumatica's under-$2,185 package, which includes implementation and is not food-specific. Fifteen Business Central Premium users are already $1,650 a month before food modules, so $1,500 is plausible only as **the inventory-statement service**, not as the system of record for production, costing, and recall. ShipHero's $15,000 a year ($1,250 a month) is a useful floor for "a real warehouse system" and a warning that ecommerce shipment pricing is the wrong meter for a frozen plant.

**Red team.** A plant the size of a frozen-novelty manufacturer may already be in an Aptean, Deacom, or SAP conversation where the implementation is the product. A $1,500 overlay loses if the buyer needs catch weight, certificates, and a mock recall inside the same login. It wins only if the pain is "the ERP says one number and the freezer says another," which is the count-and-approve workflow already described in `AGENTS.md`. Evidence that would change this: the first plant conversation reveals they have no ERP and want one. Then the honest answer is a partner implementation of Business Central or Fishbowl, not a Collective tier. Also change it if a written food-ERP quote comes back near $1,500 all-in. Right now those quotes are **NOT FOUND**, and the blog ranges are too wild to aim at.

### What not to do

- Do not lead with glasses in the price. No competitor charges a shop for Ray-Ban Meta, and the expensive vision products are robots and waste scales.
- Do not hide the price the way food ERPs do, at least on Tier 1 and Tier 2. The companies a single shop can buy without a sales call are the ones that print a number.
- Do not meter "per AI invoice" on the shop tier without saying the cap. MarketMan and WISK do, and it is the thing that makes $249 not comparable to MarginEdge.
- Do not sign a pricing promise that the inventory number is right. Competitors sell software. Liability for a wrong count is a legal question for humans (`docs/OPEN_QUESTIONS_AND_DECISIONS.md` is the register). This research does not answer it.

## Conflicts (do not average)

**Restaurant365.** Vendor finance page, fetched 2026-12-07: Professional $489 per location per month annual, $539 quarterly. G2, updated 28 July 2026: Essential $499 and Professional $749. The vendor page is stronger because it is primary and newer. The vendor's own pricing URL publishes nothing, which is why confidence stays medium. Planning figure: **$489 / $539** for the bundle the finance page describes.

**MarginEdge $95 versus $350.** b2brated.com in November 2026 still showed MarginEdge "from $95." The vendor pricing page on 2026-12-07 shows $350. Use **$350**. The $95 figure is stale.

**MarketMan unit.** Plan cards: $249 / $299 / from $449 per month, unit not stated in the fetch. MarketMan's compare page and Operators Daily (22 November 2026) say per location. An August 2026 POS Atlas note of $199 / $249 is older than the page fetched today. Planning figure: **$249 / $299 / $449 per location per month**.

**BevSpot Pro $249.** Starter $948 and Standard $1,428 are labeled per year. Pro is labeled in a way that also says "per annually," which would make Pro cheaper than Standard and is probably a page bug. Secondaries (October 2026) cannot agree whether $249 is monthly. Planning figure: use **$948 and $1,428 a year** for Starter and Standard, and treat Pro as **unpriced**.

**SOS extra user.** Plan cards say $30 per extra user. The FAQ says $25. Planning figure for the **plans** is the card ($74.95 / $144.95 / $199.95). The seat add-on should be confirmed. Confidence medium on the seat.

**Odoo currency.** Direct fetch of odoo.com/pricing on 2026-12-07 returned Canadian dollars. Odoo's Spanish locale pricing page shows US **$31.10** Standard list and **$24.90** first year, which matches October 2026 US write-ups. Planning figure for a US shop: **$31.10 per user per month** list, yearly. Do not use the CAD figure and do not use a converted CAD figure.

**BatchMaster and the other food ERPs.** More than one research site, cited second-hand by Morsa on 25 October 2026, and they do not agree. No recommended per-user figure. The planning instruction is: get a written quote, and do not put a blog range in a model.

**Katana.** Current vendor page: Free and custom Advantage. Older pages and G2 still talk about $299 or $1,500. Planning figure: **$0 under 30 SKUs, otherwise unknown**.

**inFlow monthly versus annual.** The page fetched showed annual-billed equivalents of $99 / $299 / $499 / $699. Elgrith (23 October 2026) reports month-to-month at $129 / $379 / $629 / $879. Use the annual figures as verified. Treat the monthly figures as a secondary reading.

## Questions this track should also have asked

1. **What does the Utah pilot shop already pay?** Square, QuickBooks, and a bookkeeper can already be $140 plus payroll plus a person. Our price is incremental. That number is **NOT FOUND** in the repo. It is the first fact that would move Tier 1.
2. **Who is allowed to buy at site 2?** Franchise tech adoption is a Track 1 and Track 7 question. Restaurant365's pricing page says the brand may already have a price. If the franchisor picks the stack, a pretty cafe price does not matter.
3. **Is Tier 3 a manufacturer, a distributor, or a 3PL?** entrée, BFC, and ShipHero are three different buyers. Ziegenfelder-as-example was not researched as a public filing in this track. Their actual system is **NOT FOUND**.
4. **Unlimited invoices or a cap?** MarginEdge's whole pitch is that invoices are not a meter. If we cap them, we are MarketMan. If we do not, we need a human or a model cost behind the cap. That cost was not measured here.
5. **What is a location?** WISK's definition (a separate inventory pool, not a separate address) changes the bill. Our tiers need the same definition before a hotel or a shop-plus-commissary is quoted.
6. **Do we publish the price?** The shop-tier winners in this file publish. The plant-tier incumbents do not. Publishing Tier 3 at $1,500 will attract the wrong buyer if they think it is an ERP, and hiding Tier 1 will lose the buyer who is comparing Orderly and WISK on a Tuesday night.
7. **What did failed vision companies actually charge?** Grabango and the 2020 Simbe range are too weak to learn a price from. A primary post-mortem with a contract value was **NOT FOUND**.

## What would change the recommendations

- A written Restaurant365 or MarginEdge quote for the real pilot shop that is far from the list prices. List price is not street price. Groups are told to expect a tailored number, and we do not have one.
- Pilot time logs showing the human hours per statement.
- A manufacturer who sends their current ERP invoice. Until that exists, Tier 3 is a hypothesis.
- Any of the low-confidence estimates above being replaced by the vendor's own page. The CSV label should be updated, not silently overwritten, if a later session re-checks them.

## Methods and limits

Pages were fetched or returned by web search on **2026-12-07**. Nothing behind a login was opened. No one was contacted. No trial was started. Secondary pages are labeled ESTIMATE and named in the CSV. Where two numbers conflict, both are in the CSV `notes` column and in the section above.

Searches that did not earn a row: public rate cards for BILL, Melio, Ramp, Xero, Vuzix, RealWear, TeamViewer Frontline, Scandit, Afresh, Gather AI, Manhattan, Blue Yonder, Körber, Epicor, Plex, and QAD. They may publish prices. This session did not retrieve them. That is the main reason the matrix is 81 rows rather than 100.
