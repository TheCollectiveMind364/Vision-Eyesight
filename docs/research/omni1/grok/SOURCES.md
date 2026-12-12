# Source log — omni1 Track 9

**Purpose:** Every external source used for Track 9, with what it supported.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high for pages fetched directly on December 7, 2026. Secondary articles are marked secondary.
**Related documents:** `09_website_teardown_and_spec.md`

Access date for every row is December 7, 2026, unless noted. Publisher is the site owner unless noted.

## Our site and repo

| Title | URL | Date of source | Supported |
|---|---|---|---|
| The Collective homepage (GitHub Pages) | https://thecollectivemind364.github.io/Vision-Eyesight/ | Live fetch; repo copy at `c5c4b33` | Required sentence absent; Ember "not a live" paragraph present |
| PR #52 | https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/52 | Opened 2026-12-07 | Open, unmerged, files and approval request |
| ember-3d.jpg at PR head `83639f15` | https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/83639f15ee306cdbc8c17cdaa7453693c11af5bf/website/ember-3d.jpg | Commit on the PR branch | 316,390 bytes, 864×1152, SHA-256 `289d78b41714dcfefc205293fd97b73bfc3102425da5859848bf2475bea95719`. Inspected locally. Not copied into this branch. |

## Teardowns (primary pages)

| Title | URL | What it supported |
|---|---|---|
| Linear homepage | https://linear.app/ | Promise, 50,000 teams claim, CTAs, in-page product scene, changelog date Dec 3, 2026 |
| Vercel homepage (markdown view returned by the fetch) | https://vercel.com/ | Positioning, Hobby/Pro $20 pricing, named customer claims, agent-approval line |
| Stripe homepage | https://stripe.com/ | Promise, $1.9T / 2025, 99.999% historical uptime, 200M+ subscriptions, 135+ currencies |
| Anthropic homepage | https://www.anthropic.com/ | Safety-first company promise; no assistant portrait in the extract |
| Claude product and pricing | https://claude.com/ | "Artificial intelligence" self-description; Free, Pro $20/mo or $17 annual equivalent ($200 up front), Max $100, Ultra $200 |
| Toast homepage | https://pos.toasttab.com/ | "Built For Busy," 189,000 locations as of Q3 2026, 47% revenue comparison and footnotes, $0 and $85 inactivity footnote |
| Toast pricing | https://pos.toasttab.com/pricing | Starter Kit from $0/mo, Point of Sale from $69/mo, payroll bundle $69 + $9 per employee, contract FAQ |
| MarginEdge homepage | https://www.marginedge.com/ | "AI runs the numbers," 12,000+ restaurants, $350 per location, Tom, Rob Gentry spelling |
| MarginEdge pricing | https://www.marginedge.com/pricing/ | $350 / $315 annual equivalent, add-on prices, Toast 10% pass-through and $50 suite, Ron Gentry spelling |
| Nory homepage | https://www.nory.ai/ | Promise, "up to" result tiles, named cases, $37M Series B mention, no price list |
| MarketMan homepage | https://www.marketman.com/ | Promise, 15,000+ restaurants, plans $249 / $299 / from $449, 5% tile vs FAQ 3–5% |
| 7shifts homepage | https://www.7shifts.com/ | Team-platform promise, 55K+ restaurants, free plan and 14-day trial |
| 7shifts pricing | https://www.7shifts.com/pricing | Comp $0, Essentials $39.99, Pro $79.99, Premium $134.99 per location per month |
| Owner.com homepage | https://www.owner.com/ | Discovery promise, outcome wall, demo/report CTAs, no price, footer legal links, WebSite schema |
| Square restaurants | https://squareup.com/us/en/point-of-sale/restaurants | Rush promise, plans $0 / $49 / $149 per location, no locked-in contracts, offline-payment caveat |
| Intercom homepage | https://www.intercom.com/ | Fin as named AI agent, $19 per seat + $0.99 per outcome, 76% resolution claim, trial CTA |
| Notion homepage | https://www.notion.com/ | "Shared brain" promise, agents without a human mascot, no price on the fetch |
| Restaurant365 homepage | https://www.restaurant365.com/ | Kitchen-and-books promise, 60,000+ locations, percent tiles, demo CTA, no price |
| Supy homepage | https://www.supy.io/ | Inventory/procurement promise, 5,000+ restaurants, manager sign-off line, no price |

## Standards and SEO

| Title | URL | Publisher / date | Supported |
|---|---|---|---|
| Web Content Accessibility Guidelines (WCAG) 2.2 | https://www.w3.org/TR/WCAG22/ | W3C Recommendation, 12 December 2024 | Contrast 4.5:1, focus not obscured 2.4.11, target size 2.5.8, pause/stop/hide 2.2.2. This dated Recommendation was the latest published version linked from that URL. |
| Web Vitals | https://web.dev/articles/vitals | web.dev, published May 4, 2020, last updated October 31, 2024 | LCP 2.5s, INP 200ms, CLS 0.1, 75th percentile. Field data not a lab substitute. |
| SEO Starter Guide | https://developers.google.com/search/docs/fundamentals/seo-starter-guide | Google Search Central | No ranking trick; titles and headings for people; changes can take weeks. |

## Secondary sources (not used as our price)

| Title | URL | Publisher / date | Why it is secondary | Supported |
|---|---|---|---|---|
| Nory pricing UK 2026 | https://stocktap.net/guides/nory-pricing-uk | StockTap, Shaun McManus, 27 November 2026 | Operator blog, not Nory's price list | Says Nory has no pricing page and that an ROI calculator uses £299 per site per month. Not adopted as Nory's price. |
| Nory review 2026 | https://stocktap.net/guides/nory-review-uk-pub | StockTap, 27 November 2026 | Same | Repeats the calculator figure and named customers. |
| Nory product summary | https://foodbusinessapps.com/sites/site/nory | Food Business Apps, reviewed 29–30 September 2026 | Directory | Quote-only pricing, 12-month term, 90-day notice. Not re-checked against Nory's terms PDF. |
| Nory US expansion | https://restauranttechnologynews.com/2026/03/nory-expands-into-u-s-as-restaurants-seek-ai-tools-to-manage-rising-costs/ | Restaurant Technology News, March 3, 2026 | Trade press | Vendor-stated labor and waste ranges. Not used in our copy. |
| MarginEdge older directory prices | https://invoiceextractor.ai/blog/marginedge-pricing | InvoiceExtractor, November 2026 | Blog | Says some directories still show $300 or $330. Rejected in favor of MarginEdge's own $350 page. |
| BOHStack MarginEdge pricing notes | https://bohstack.com/inventory/marginedge-pricing-2026/ | BOHStack, reviewed 27 November 2026 | Secondary arithmetic on vendor pages | Used only as a pointer. Toast fee wording was confirmed on MarginEdge's own FAQ instead. |

## Searches that did not become sources

- `https://www.apicbase.com/` returned a regional login wall, not a marketing teardown. Not counted as one of the 15.
- Nory's own pricing URL was not a public price list in the secondary reports, and the homepage fetch contained no price. No Nory price is treated as verified.
- PageSpeed Insights / CrUX for the Pages URL: not run. Field Core Web Vitals are NOT MEASURED.
- A primary source that resolves "Rob Gentry" versus "Ron Gentry" on MarginEdge's own pages: NOT FOUND.

## In-repo sources (not web URLs)

Cited by path in the track file: `docs/collective_si_website_plan.md`, `docs/food_industry_operator.md`, `docs/vision_and_problems.md`, `docs/collective_website_implementation_2026-12-04.md`, `docs/PLATFORM_DECISION.md`, `docs/project_status_register.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/PRESERVATION_AND_CHANGE_POLICY.md`, `Ember/README.md`, `Ember/persona/IDENTITY.md`, `Ember/persona/SYSTEM_INSTRUCTIONS.md`, `Ember/architecture/BOUNDARIES.md`, `Ember/knowledge/COLLECTIVE_PUBLIC.md`, `website/README.md`, `website/index.html`, `website/script.js`, `website/styles.css`, `website/privacy.html`, `website/ember-chat-config.js`, `.github/workflows/pages.yml`.

## Pricing session — December 7, 2026

Access date December 7, 2026. MarginEdge, MarketMan, Toast, Square, 7shifts, Nory, Restaurant365, Intercom, and Claude consumer prices used in the pricing files are the same-day primary reads already logged above. They were not all fetched a second time.

| Title | URL | What it supported |
|---|---|---|
| WISK pricing | https://www.wisk.ai/price | Single-venue food or beverage $249 a month, bundle $399, setup $750 or $1,250, annual savings advertised at 17% |
| WISK pricing secondary | https://techyorker.com/products/wisk/pricing/ | November 18, 2026 secondary. Invoice and SKU caps. Not used as the primary price. |
| WISK manual-inventory blog | https://www.wisk.ai/blog/whats-the-real-cost-of-doing-bar-and-restaurant-inventory-by-hand | Attributes about three hours a week to Oracle Hospitality and Technomic. Underlying survey not opened. |
| ClearCogs on SynergySuite time audit | https://www.clearcogs.com/blog/restaurant-inventory-count-manager-time-multi-unit/ | 17 hours a week claim, different scope. Not averaged with the three-hour figure. |
| TouchBistro 2026 American State of Restaurants (PDF) | https://www.touchbistro.com/wp-content/uploads/2026/01/TouchBistro-2026-American-State-of-Restaurants-Report.pdf | $196 a month average technology spend. Fieldwork October 2–25, 2025. More than 600 full-service respondents. |
| Fourth / QSR Magazine State of Restaurant Operations 2026 (PDF) | https://www.fourth.com/wp-content/uploads/2026/04/State_of_Restaurant_Operations_2026.pdf | n=112. Half report food-cost forecast variance under 5%. Waste or spoilage cited by 54%. Mostly multi-unit leaders. |
| BLS food service managers | https://www.bls.gov/ooh/management/food-service-managers.htm | May 2025 median $69,390, $33.36 an hour. National employment and wage table also at https://data.bls.gov/oesprofile/?occupation=119051&year=2025 |
| Utah wage compilations of BLS | https://wheretoearn.com/salary/food-service-managers/utah/ and https://americabynumbers.com/salary/food-service-managers-salary-in-utah/ | Secondary. Utah median $69,480, May 2025 OEWS as they cite it. National figure preferred. |
| National Restaurant Association Utah fact sheet | https://restaurant.org/getmedia/bf909890-31b7-4a91-9ac9-cba7c57f9a9d/2026_state_fact_sheets_ut.pdf | 6,415 Utah restaurant locations, 2025 data. $13.6 billion state sales. |
| IBISWorld ice cream shops | https://www.ibisworld.com/united-states/number-of-businesses/ice-cream-stores/4317/ | Public FAQ: 12,781 businesses in 2025. |
| IBISWorld juice and smoothie bars | https://www.ibisworld.com/united-states/industry/juice-smoothie-bars/4325/ | Public FAQ on the November 2026 page: 5,975 businesses in 2026. |
| SmoothieAtlas | https://smoothieatlas.com/data/ | 17,164 smoothie and juice bar listings, November 2026, Overture Maps. Broader than IBIS. |
| Anthropic API pricing | https://platform.claude.com/docs/en/about-claude/pricing | Haiku 5.5 $0.10 / $0.50 per million tokens under 100k prompt tokens. Sonnet 5.5 $2 / $10. |
| ReFED Pact 2025 data report (PDF) | https://refed.org/uploads/pact-data-report-2025-final.pdf | Corporate dining food efficiency 3.99% of purchases, 2024 data. Not all restaurants. |
| ReFED foodservice fact sheet | https://refed.org/downloads/by-sector-foodservice-2025.pdf | Surplus food from foodservice $157 billion in 2024, stated as 14% of foodservice sales. Different metric from the 3.99% rate. |
| Baskin-Robbins Item 19 compilations | https://freefdds.com/fdd/baskin-robbins and https://fddtable.com/franchise/baskin-robbins/ | Secondary reports of the 2026 FDD: average AUV $526,669, median $503,430, fourth-quartile average $263,978, n=814, fiscal 2025. The FDD PDF was not opened here. |

### Pricing searches that stayed NOT FOUND

- A primary survey of ice cream or juice-shop owners stating a maximum price.
- xtraCHEF's dollar price on Toast's pricing page (it is an add-on with no number in the earlier fetch).
- The pilot shop's sales, food cost, and invoice count.
- A Census or NRA national count of all US restaurant locations opened as its own table this session.
- Square or Toast marketplace revenue-share percentages.
- Utah SBIR or state grant terms. Not searched in depth. Funding is partial in Track 7.

## Devices, Ember's model, and Ziegenfelder — December 7, 2026

| Title | URL | What it supported |
|---|---|---|
| Square Handheld | https://squareup.com/us/en/hardware/handheld | $399, or $37 a month for 12 months as financing |
| Square Terminal | https://squareup.com/us/en/hardware/terminal | $299, or $27 a month for 12 months as financing |
| Ray-Ban Meta glasses | https://www.meta.com/ai-glasses/ray-ban-meta/ | Gen 2 from $379, Gen 3 from $449. FAQ: no monthly fee. No business fleet plan found. |
| Esper MDM pricing | https://www.esper.io/pricing | $2, $4, or $6 per device per month. 25-device minimum. |
| Toast extra devices | https://whichpos.com/toast-pricing | Secondary, October 20, 2026. Claims +$50 a month per extra terminal from Toast checkout. Not re-read on a Toast page. |
| OpenAI GPT-4.1 mini | https://developers.openai.com/api/docs/models/gpt-4.1-mini | $0.40 / $1.60 per million tokens. Page marks the model deprecated. This is the default name in `Ember/service/server.js`. |
| inFlow pricing | https://www.inflowinventory.com/software-pricing-inflow-2026 | Inventory plans $99 to $699 a month on annual billing, users included |
| SOS Inventory pricing | https://sosinventory.com/pricing/ | $74.95 to $199.95. Extra users shown as both $30 and $25 on the same page. |
| Newsweek on Twin Pops | https://www.newsweek.com/kids-popsicles-now-have-a-new-ingredientparents-may-not-want-to-say-what-11726284 | March 25, 2026. Wheeling, West Virginia. Kevin Heller. Retail bag price. |
| Intelligencer on Ziegenfelder | https://www.theintelligencer.net/news/top-headlines/2022/07/ziegenfelder-to-expand-production-increase-starting-wage-to-15-an-hour/ | July 8, 2022. Wheeling address, about 200 people, plants also named in Chino and Denver, Armstrong Group. |
| Ziegenfelder contact | https://www.ziegenfelder.com/contact/contact-ziegenfelder/148 | Wheeling mailing address |
| WTRF, July 20, 2026 | https://www.wtrf.com/news/how-one-wheeling-factory-stays-cool-during-the-summer-heat/ | Floor and freezer temperatures. "More than a million" treats line. |
| WTRF, May 14, 2026 | https://www.wtrf.com/top-stories/ziegenfelder-hiring-seasonal-employees-for-summer-in-wheeling/ | Conflicts with the July output figure. "700 million cases" not used for planning. |
| Twin Pops bonus note | https://twinpops.com/ziegenfelder-thanks-employees-for-working-during-pandemic-with-750000-in-bonuses/ | Headcount story: about 150 in Wheeling and about 200 at two other factories. Conflicts with the 2022 article. |

Cin7, Fishbowl, Katana, MRPeasy, Extensiv, Deposco, and Aptean or JustFood prices used in `WAREHOUSE_PRICING.md` are secondary or quote-only, as labeled there. They were not all re-opened on the vendor's own price page in this pass. Aptean publishes no list price.

# SOURCES.md — omni1, Grok, Track 3

**Title:** Session source log
**Purpose:** Every source used in this session. The same log is stored as `SOURCES_competitors.md` because the task asked for that filename. If the two diverge, `SOURCES_competitors.md` is the one edited for the pricing matrix.
**Status:** research
**Contributor:** Grok
**Date:** 2026-12-07
**Related documents:** `SOURCES_competitors.md`, `competitors.csv`, `03_competitive_teardown.md`

The detailed log below is the same set of URLs as `SOURCES_competitors.md`. Date accessed for every source: 2026-12-07.

Nothing behind a login was used. No one was contacted. Prices that came only from a search-engine summary, without the underlying page text, were not entered.

## How to read a row in the matrix

- **VERIFIED** means the dollar or the "no dollar" fact was on a vendor page fetched this session, or on a vendor page whose text was returned in search results and cited by URL.
- **ESTIMATE** means a secondary page. If that page claims it read the vendor, the CSV says so. Conflicting estimates are not averaged.
- **NOT FOUND** means the product is real in the sources named, and a public price was not retrieved.

Unique source URLs: 53. Matrix rows: 81.

## Sources

| Source URL | Publisher (from the URL) | Date of source | Accessed | Supports |
|---|---|---|---|---|
| https://www.marginedge.com/pricing/ | www.marginedge.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | MarginEdge |
| https://www.marketman.com/pricing-for-restaurant-inventory-management-system | www.marketman.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | MarketMan |
| https://www.wisk.ai/price | www.wisk.ai | Current as accessed, except where the teardown names an older date | 2026-12-07 | WISK |
| https://www.restaurant365.com/finance/ | www.restaurant365.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Restaurant365 |
| https://support.toasttab.com/en/article/xtraCHEF-by-Toast-Requesting-a-Demo | support.toasttab.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | xtraCHEF by Toast |
| https://www.g2.com/products/craftable/pricing | www.g2.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Craftable |
| https://www.b2brated.com/software/restaurant-inventory | www.b2brated.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Apicbase, Nory |
| https://www.getmeez.com/pricing | www.getmeez.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | meez |
| https://bevspot.com/plans-pricing/ | bevspot.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | BevSpot |
| https://getorderly.com/pricing | getorderly.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Orderly |
| https://techyorker.com/compare/recipal-vs-optimum-control/ | techyorker.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Optimum Control |
| https://supy.io/supy-pricing | supy.io | Current as accessed, except where the teardown names an older date | 2026-12-07 | Supy |
| https://www.operatorsdaily.com/blog/inventory-management-software-multi-location-restaurants | www.operatorsdaily.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Crunchtime, BlueCart, BinWise |
| https://appdemo.partender.com/pricing.html | appdemo.partender.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Partender |
| https://www.gappsy.com/tools/craftable/alternatives/ | www.gappsy.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Galley Solutions |
| https://www.synergysuite.com/plans/ | www.synergysuite.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | SynergySuite |
| https://www.yellowdogsoftware.com/pricing | www.yellowdogsoftware.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Yellow Dog Software |
| https://www.recipal.com/inventory-pricing | www.recipal.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | ReciPal |
| https://www.voiceordersolutions.com/blog/best-restaurant-analytics-software | www.voiceordersolutions.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Tenzo, Avero |
| https://www.7shifts.com/pricing/ | www.7shifts.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | 7shifts |
| https://pos.toasttab.com/pricing | pos.toasttab.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Toast POS |
| https://squareup.com/us/en/point-of-sale/restaurants | squareup.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Square for Restaurants, Upserve |
| https://www.lightspeedhq.com/pos/restaurant/pricing/ | www.lightspeedhq.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Lightspeed Restaurant |
| https://www.touchbistro.com/pricing/ | www.touchbistro.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | TouchBistro |
| https://www.spoton.com/pricing/ | www.spoton.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | SpotOn |
| https://www.clover.com/pricing | www.clover.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Clover |
| https://hackceleration.com/labs/pricing-index/restaurant-pos-pricing | hackceleration.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Loyverse, Rezku, HungerRush, SumUp POS |
| https://whichpos.com/pos-price-comparison | whichpos.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Shopify POS, Revel Systems |
| https://www.inflowinventory.com/software-pricing-inflow-2026 | www.inflowinventory.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | inFlow Inventory |
| https://www.zoho.com/inventory/pricing/ | www.zoho.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Zoho Inventory |
| https://www.sortly.com/pricing/ | www.sortly.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Sortly |
| https://www.cin7.com/pricing/ | www.cin7.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Cin7 Core, Cin7 Omni |
| https://katanamrp.com/pricing/ | katanamrp.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Katana |
| https://www.fishbowlinventory.com/pricing | www.fishbowlinventory.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Fishbowl Inventory, Fishbowl Advanced Manufacturing |
| https://sosinventory.com/pricing/ | sosinventory.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | SOS Inventory |
| https://www.odoo.com/es_ES/pricing | www.odoo.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Odoo |
| https://quickbooks.intuit.com/pricing/ | quickbooks.intuit.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | QuickBooks Online |
| https://www.unleashedsoftware.com/pricing/ | www.unleashedsoftware.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Unleashed |
| https://www.finaleinventory.com/pricing | www.finaleinventory.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Finale Inventory |
| https://www.mrpeasy.com/pricing/ | www.mrpeasy.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | MRPeasy |
| https://craftybase.com/pricing | craftybase.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Stocksmith (formerly Craftybase) |
| https://www.microsoft.com/en-us/dynamics-365/products/business-central/pricing | www.microsoft.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Dynamics 365 Business Central |
| https://www.acumatica.com/pricing/ | www.acumatica.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Acumatica |
| https://morsa.ai/guides/erp-for-food-manufacturers | morsa.ai | Current as accessed, except where the teardown names an older date | 2026-12-07 | Aptean Food and Beverage ERP (includes JustFood), Deacom (ECI), BatchMaster, Sage X3, SYSPRO, Infor CloudSuite Food and Beverage (+8 more) |
| https://www.netsuite.com/portal/industries/food-and-beverage.shtml | www.netsuite.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Oracle NetSuite |
| https://wherefour.com/pricing/ | wherefour.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Wherefour |
| https://www.shiphero.com/pricing/ | www.shiphero.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | ShipHero |
| https://www.logiwa.com/pricing | www.logiwa.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Logiwa |
| https://wmscost.com/vendors/3pl-central-extensiv | wmscost.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Extensiv |
| https://www.warebin.com/warehouse-software-pricing | www.warebin.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Infoplus |
| https://aipicksy.com/compare/ai-restaurant-food-waste-measurement | aipicksy.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Winnow, Leanpath, Orbisk |
| https://www.teardown.ai/companies/simbe-robotics | www.teardown.ai | Current as accessed, except where the teardown names an older date | 2026-12-07 | Simbe Robotics (Tally), Focal Systems, Grabango |
| https://saasbrowser.com/en/saas/108085/dexory | saasbrowser.com | Current as accessed, except where the teardown names an older date | 2026-12-07 | Dexory |

## Additional sources cited in the teardown but not a matrix row's only URL

| Source | Publisher | Source date | What it supported |
|---|---|---|---|
| https://bohstack.com/inventory/marginedge-pricing-2026/ | BOHStack | Reviewed 27 Nov 2026 | MarginEdge onboarding package dollars. ESTIMATE. The vendor pricing page confirms onboarding exists and does not list these dollars. |
| https://benvo.io/compare/marketman | Benvo | 4 Nov 2026 | MarketMan subscription agreement: 12-month minimum on monthly billing, 60-day notice. ESTIMATE. Not re-read as the legal PDF. |
| https://www.marketman.com/compare/marketman-vs-restaurant365 | MarketMan | Accessed via search 2026-12-07 | MarketMan's own compare page says plan prices are per location. |
| https://www.operatorsdaily.com/blog/inventory-management-software-multi-location-restaurants | Operators Daily | 22 Nov 2026 | Multi-location inventory roundup. Used for Crunchtime, BlueCart, BinWise, and as a second reading of MarketMan's unit. |
| https://www.g2.com/products/restaurant365/pricing | G2 | Updated 28 Jul 2026 | Restaurant365 Essential $499 and Professional $749. Conflicts with the vendor finance page. |
| https://www.g2.com/products/craftable/pricing | G2 | Updated 28 Jul 2026 | Craftable $99/user versus a $250/location sentence in the same page's FAQ. Not used as a planning price. |
| https://www.b2brated.com/software/restaurant-inventory | B2BRated | November 2026 | Apicbase, Nory, Supy starting figure, and a stale MarginEdge $95 that was rejected. |
| https://invoiceextraction.com/blog/partender-pricing | InvoiceExtraction | 12 Oct 2026 | Partender $299 / $199 reading, in conflict with the demo pricing page. |
| https://invoiceextraction.com/blog/bevspot-pricing | InvoiceExtraction | 6 Oct 2026 | BevSpot per-location reading and the Pro $249 unit problem. |
| https://restauranttechcompare.com/restaurant-inventory/xtrachef/pricing/ | RestaurantTech Compare | 17 Oct 2026 | Re-check of xtraCHEF $179 / $279. |
| https://elgrith.com/blog/inventory-management-software-cost-2026 | Elgrith | 23 Oct 2026 | inFlow month-to-month figures and a note that Zoho geo-priced to rupees. Annual inFlow figures used here are from inFlow's own page. |
| https://www.wisk.ai/blog/wisk-vs-craftable-for-finance-teams | WISK | 26 Oct 2026 | WISK blog stating $249/$399 are annual-billed rates. |
| https://www.wisk.ai/hilton-pricing | WISK | Page current; internal note dated 2026-07-18 in the extract | Hilton-specific setup fee differs from the public $750. Not used as the general price. |
| https://hackceleration.com/labs/pricing-index/restaurant-pos-pricing | Hack'celeration | 2026 index | Clover bundle estimates, Loyverse, Rezku, HungerRush, SumUp. Secondary. |
| https://whichpos.com/pos-price-comparison | WHICHpos | 20 Oct 2026 | Shopify POS estimate and the claim that Revel is no longer sold to new merchants. |
| https://morsa.ai/guides/erp-for-food-manufacturers | Morsa | Prices read 25 Oct 2026 | Food ERP quote-only status and the conflicting research ranges. Morsa is a vendor of an adjacent product. Ranges are not adopted. |
| https://www.teardown.ai/companies/simbe-robotics | Teardown.ai | Undated page retrieved 2026-12-07 | Simbe RaaS model, Focal acquisition, Grabango wind-down claim. The $2,000–$4,000 figure is traced to a 2020 interview, not this page's own measurement. |
| https://thespoon.tech/simbe-robotics-announces-new-tally-3-0-shelf-scanning-robot/ | The Spoon | 22 Oct 2020 | Simbe $2,000–$4,000 per store per month. Old. Low confidence for 2026. |
| https://aipicksy.com/compare/ai-restaurant-food-waste-measurement | AIPicksy | 10 Oct 2026 | Winnow, Leanpath, Orbisk pricing structure with no dollars. |
| https://www.voiceordersolutions.com/blog/best-restaurant-analytics-software | Voice Order Solutions | 26 Oct 2026, re-check claimed Nov 2026 | Tenzo and Avero figures. ESTIMATE. |
| https://techyorker.com/compare/recipal-vs-optimum-control/ | TechYorker | Checked Oct 2026 | Optimum Control prices cited from tracrite.net. ESTIMATE. |
| https://fitsmallbusiness.com/quickbooks-online-comparison/ | Fit Small Business | 5 Oct 2026 | Which QuickBooks plans include inventory, and user caps. Plan dollars were also on Intuit's own pages. |
| https://cdn-dynmedia-1.microsoft.com/is/content/microsoftcorp/microsoft/bade/documents/products-and-services/en-us/bizapps/Dynamics-365-Licensing-Deck-March-2026-PUB.pdf | Microsoft | March 2026 | Business Central Team Members at $8 per user per month. |
| https://www.odoo.com/pricing | Odoo | Fetched 2026-12-07 | Geo-priced Canadian dollar page. Not used as the US planning figure. |
| https://www.warebin.com/warehouse-software-pricing | Warebin | 16 Aug 2026 | Logiwa, Extensiv, and Infoplus had no public dollars. Warebin sells a warehouse product, so the observation used is only the absence of a price. |
| https://wmscost.com/vendors/3pl-central-extensiv | wmscost.com | 22 Sep 2026 | Extensiv pricing URL 404 and plan pages without dollars. |
| https://saasbrowser.com/en/saas/108085/dexory | SaaS Browser | Directory date in page: 8 Feb 2025 | Rejected $219 Dexory figure. Cited only so it is not reused. |
| https://pos.toasttab.com/blog/on-the-line/toast-pricing | Toast | 25 Nov 2026 | Restatement of Toast $0 / $69 / custom. |
| https://support.toasttab.com/en/article/xtraCHEF-by-Toast-Requesting-a-Demo | Toast Support | Updated 29 Jul 2026 | xtraCHEF Essentials $179 and Pro $279. |

## Not used

Search-tool syntheses that named a price without returning the underlying page text (a BILL.com and Melio summary in one search response) were not entered. Directory prices that conflict with a vendor page fetched the same day were recorded as conflicts and not adopted (MarginEdge at $95, Katana at $1,500, Dexory at $219, BatchMaster research ranges).

