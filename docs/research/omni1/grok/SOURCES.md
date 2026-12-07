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
