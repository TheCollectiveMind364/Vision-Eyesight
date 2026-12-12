# Track 9 — Website teardown and spec, and how Ember is shown

**Later fact, December 7, 2026:** James merged pull request #52. The homepage portraits, chat launcher, and chat header use `website/ember-3d.jpg`. Passages below that call PR #52 open, or that call the live portrait an illustration only, are the state of this research when it was written. They are kept. The current rule is in `Ember/persona/IDENTITY.md`.

**Purpose:** Answer every Track 9 question, recommend a site a shop owner and a skeptical designer can both use, and say what to do with Ember's portrait.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high on what our site and PR #52 actually contain, and on prices read from vendor pricing pages. Medium on pattern lessons from marketing homepages (copy changes often). The portrait recommendation is an opinion, labeled below. Field Core Web Vitals for our URL were not measured.
**Related documents:** `00_REPO_ORIENTATION.md`, `SOURCES.md`, `DECISIONS_FOR_HUMANS.md`, `PROGRESS.md`, `docs/collective_si_website_plan.md`, `docs/food_industry_operator.md`, `Ember/persona/IDENTITY.md`, https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/52

## Top findings and decisions

1. **VERIFIED, high.** The required sentence — "Collective SI is the Future and you can help build it today." — is in `docs/collective_si_website_plan.md` and was absent from `website/index.html` and from the live page at `https://thecollectivemind364.github.io/Vision-Eyesight/` when both were read on December 7, 2026. This branch adds that exact sentence in the hero. It does not remove the existing headline.
2. **VERIFIED, high.** In ten seconds the live homepage promises a shared future ("A better future is built together"), not a result for a shop. There is no price, no customer proof, no food-business offer, no terms page, and no accessibility statement. The Ember section says the chat is not a live service. The script still injects "Talk with Ember." `EMBER_API_URL` is empty, so the submit path does not send the message.
3. **VERIFIED, high.** PR #52 is open and unmerged. It would show a 316 KB, 864×1152 hyper-realistic JPEG in two portrait slots and leave the chat on `ember.svg` (3,965 bytes). `Ember/persona/IDENTITY.md` still names the SVG as canonical until a replacement is explicitly approved. **OPINION, medium-high:** do not merge PR #52. Keep `ember.svg` on every surface until James Robert Berry and Robbie both sign off, and only then consider a revised portrait. The picture can be read as a photograph of a real person. Ember's identity rules forbid that implication.
4. **VERIFIED, high.** Public list prices a shop owner can check today, read December 7, 2026: MarginEdge $350 per location per month, or $315 a month if prepaid annually; MarketMan Starter $249, Growth $299, Enterprise from $449 per month; Square restaurant plans $0, $49, and $149 per location per month; 7shifts Comp $0, Essentials $39.99, Pro $79.99, Premium $134.99 per location per month; Toast Starter Kit software from $0 per month on pay-as-you-go, Point of Sale from $69 per month. Processing, hardware, onboarding, and add-ons sit on top of several of those headlines. Our site should not publish a price until humans set an offer.
5. **VERIFIED where measured, medium overall.** Sample text colors on the current dark theme clear WCAG 2.2 AA contrast (4.5:1) in the pairs calculated below. The skip link, `lang="en"`, one `h1`, and a labeled chat field are real passes. The fixed Ember card and the chat launcher share the bottom-right corner, which can hide focus (WCAG 2.2 success criterion 2.4.11). Guide copy is 10px, and 9px under 480px. Reduced motion stops transitions and smooth scroll, not every CSS animation. Core Web Vitals for the live URL were **not measured**.
6. **OPINION, medium.** Keep the movement homepage. Add a honest shop path and a demo that says DEMO on it. Do not rebuild the site into a MarginEdge-style sales page, and do not let Ember "run the shop" in the copy. Three public names are in play (The Collective, Collective SI, Collective Vision). Humans should pick which one leads a shop conversation. Until then, show all three without pretending they are one launched product.

Decisions only James and Robbie can close are in `DECISIONS_FOR_HUMANS.md`. The portrait is blocked. This branch does not ship `ember-3d.jpg`.

---

## 1. Comparative teardowns

Fifteen sites. Eight deep, seven short. Each URL was fetched on December 7, 2026. Quotes are short and attributed. Vendor statistics are the vendor's claims, not results The Collective may repeat.

A sixteenth candidate, `https://www.apicbase.com/`, returned a login wall rather than a marketing page. It is not counted. The search is logged in `PROGRESS.md`.

### How to read a price

"Starts at" means the vendor's own floor, not a typical bill. Card rates, per-employee fees, onboarding, and hardware are often extra. Where two public numbers disagreed, both are shown.

### Deep 1 — Linear

- **URL:** https://linear.app/
- **Above the fold:** "The product development system for teams and agents." A second line says it is purpose-built for planning and building products, "Designed for the AI era."
- **Proof:** "Linear powers over 50,000 product teams." Named quotes from Gabriel Peal (OpenAI) and Nik Koblov (Ramp). Customer stories are a link, not a logo wall of unverifiable counts in the hero.
- **CTAs:** "Get started" and "Contact sales."
- **Pricing:** Not on the homepage fetched. Withheld from the first screen.
- **Demo:** The page is the demo. A fake product issue (DRV-8852, "Faster app launch") plays out as a designed artifact. It is not captioned "this is a demo," but the issue keys and the car-software story are obviously a product illustration.
- **Nav / pages:** Product story, features (planning, AI, code review), changelog (a December 3, 2026 note on Linear Documents), customers.
- **Tone:** Dense, quiet, craft-led. Almost no stock photography. UI is the visual system.
- **Accessibility / trust:** The illustration is intricate. A text fetch cannot prove keyboard behavior. The trust move is specificity (a real-looking issue, named people, a dated changelog) rather than a round "AI-powered" badge.
- **Steal:** One concrete scene of the product doing a job, with a date on the changelog.
- **Avoid:** Adopting their audience. Linear sells to product teams. A shop owner does not need a cycle number.

### Deep 2 — Vercel

- **URL:** https://vercel.com/
- **Above the fold (markdown view served to the fetcher):** "Vercel is the agentic infrastructure company." Deploy, run, and let agents keep improving it. The fetcher received Vercel's markdown representation of the homepage; treat fine layout details as unseen.
- **Proof:** Named outcomes: Notion "powers millions of agent conversations daily"; OpenEvidence "cut serverless spend 90%" while "serving 650,000 doctors"; Klaviyo "512 employees shipped 356 apps" in two weeks. Open-source scale claims include Next.js "90M+ weekly npm downloads, November 2026."
- **CTAs:** Start / deploy paths, plus Enterprise "Contact sales."
- **Pricing:** On the same document. Hobby is free. Pro is "$20 monthly platform fee" including one deploying seat and "$20 of usage credit." Extra seats "$20 each per month." Usage beyond the credit is billed. Enterprise is custom.
- **Demo:** Code blocks a developer can copy (`vercel`, plugin install). Not labeled a toy demo. They are setup instructions.
- **Nav / pages:** Products, pricing, customers, docs, changelog, templates, enterprise.
- **Tone:** Technical, second person, short sentences. The visual system in text is product-module lists, not a mascot.
- **Accessibility / trust:** They publish plan limits and say the agent is read-only by default until a person approves a plan. That approval line is the pattern we already believe in.
- **Steal:** Say what the machine will not do until a person approves.
- **Avoid:** Usage-based pricing theater before we have a meter, a bill, or a customer.

### Deep 3 — Stripe

- **URL:** https://stripe.com/
- **Above the fold:** "Financial infrastructure to grow your revenue." The subline is accept payments, offer business banking, and implement revenue models, "from your first transaction to your billionth." A footnote marker sits on "business banking."
- **Proof:** "135+ currencies," "$1.9T in payments volume processed in 2025," "99.999% historical uptime," "200M+ active subscriptions" on Stripe Billing. "50% of Fortune 100" have used Stripe. Named quotes from Mindbody, Jobber, Substack, and Lightspeed. These are Stripe's figures.
- **CTAs:** The fetch shows product paths and an annual letter more than a single button label. Pricing is a known Stripe section; this homepage fetch did not present one number as "the" price. **NOT FOUND** on this fetch: a single starter monthly fee. Stripe's public pricing is product-by-product. Do not invent one.
- **Demo:** A card form with "4242…" and a fraud-analysis animation. It behaves like a product sketch. It is not captioned as sample data in the text extract. The test card number is a familiar Stripe convention.
- **Nav / pages:** Payments, billing, enterprise, startups, platforms, documentation.
- **Tone:** Infrastructure, calm, numeric. No assistant with a face.
- **Accessibility / trust:** Footnotes and "historical uptime" are more honest than an unqualified "always up." Still a vendor page.
- **Steal:** Put the definition of the number next to the number (volume, year, what "historical" means).
- **Avoid:** Borrowing $1.9T-style scale. We have no processed volume to report.

### Deep 4 — Anthropic and Claude

- **URLs:** https://www.anthropic.com/ and https://claude.com/ (same day).
- **Above the fold (Anthropic):** "AI research and products that put safety at the frontier." The company line is a public benefit corporation "dedicated to securing its benefits and mitigating its risks."
- **Above the fold (Claude):** "Question what's next." "Your thinking partner for big ambitions." The FAQ says Claude "is an artificial intelligence, trained by Anthropic."
- **Proof:** Model announcements with dates (the homepage named November 9, 2026 releases). No customer-count hero on the Anthropic extract. No human portrait of "Claude."
- **CTAs:** Try Claude. Pricing is on the Claude page itself.
- **Pricing (Claude, VERIFIED on the page):** Free. Pro "$17 per month with annual subscription discount ($200 billed up front). $20 if billed monthly." Max $100 per month. Ultra $200 per month. The page says prices exclude tax and can change. Team and Enterprise exist; their dollar amounts were **not** in the extract.
- **Demo:** None on the Anthropic homepage extract. Claude's demo is the product, behind an account.
- **Nav / pages:** Research, news, Claude product, pricing, FAQ.
- **Tone:** Safety first on the company site. A named assistant on the product site, described as software, not as a woman or a coworker with a biography.
- **Accessibility / trust:** The FAQ answers "what is Claude" with "artificial intelligence." That is the minimum bar Ember's first sentence should also clear.
- **Steal:** The first self-description is "an artificial intelligence."
- **Avoid:** A photoreal face. Anthropic does not need one to make Claude feel specific. A face that looks like a photograph creates a problem they chose not to have.

### Deep 5 — Toast

- **URLs:** https://pos.toasttab.com/ and https://pos.toasttab.com/pricing
- **Above the fold:** "Built For Busy." "The POS built for peak volume, slim margins, and complexity at scale — trusted by 189,000 locations" with a dagger. The page says the dagger is "As of Q3 2026."
- **Proof:** 189,000 locations (vendor, Q3 2026). A revenue comparison: "Revenue at Toast restaurants is on average more than 47% greater than the average US restaurant," with a footnote. The footnote cites IBISWorld 2025 U.S. restaurant average revenue of $1.2M and average annual GMV for U.S. Toast customers in 2025 of $1.8M. Math: 1.8 / 1.2 = 1.5, which is 50% higher. "More than 47%" is consistent with that ratio and with rounding. It is not evidence that Toast caused the gap. Toast customers are not a random sample of restaurants. Several result tiles say the customer was compensated or that results were self-reported.
- **CTAs:** Email capture, "Contact us," sales phone (857) 301-6002, and on pricing "Shop Now" / "Get a Demo" / "Get a Quote."
- **Pricing (VERIFIED on the pricing page):** Starter Kit "Starts at $0/mo" for pay-as-you-go, new customers, single locations, first terminal. Point of Sale "Starts at $69/mo." Build Your Own is custom. A new-restaurant payroll bundle is shown as "$69/month + $9 per employee" (a $90 figure is struck in the extract). The FAQ says pay-as-you-go is $0 software because the card rate is higher, inactivity and cancellation fees can apply, the initial term is typically 24 months, and an early termination fee typically applies. Homepage footnote: "$0 applies to first device hardware only on Pay-As-You-Go Plan. Software and processing fees apply. $85/mo inactivity fee may apply."
- **Conflict on the $0 claim:** The hero math and the footnotes are both from Toast. The stronger reading is the footnotes plus the pricing FAQ, because they define what $0 excludes. Recommended planning figure for "what a shop actually pays": not $0. Software can start at $0 or $69, and processing, hardware, add-ons, and contract terms dominate. Confidence: high that those are the published floors; low if someone treats $0 as the cost of running a restaurant on Toast.
- **Demo:** "See Toast in action" is a sales path, not an in-page simulator in the extract.
- **Nav / pages:** Product, pricing, a long compare-plans table, add-ons (xtraCHEF inventory is an add-on, not in the $0 kit).
- **Tone:** Operator slang, busy, phone numbers visible, footnotes doing real work.
- **Accessibility / trust:** Footnotes are a trust pattern. The 47% line is easy to misuse. Email capture for marketing is disclosed ("Email used for marketing. See our Privacy Statement").
- **Steal:** Footnotes that say who was paid and that individual results vary.
- **Avoid:** A location count or a revenue lift. We do not have one. Also avoid a 24-month contract story until humans write an offer.

### Deep 6 — MarginEdge

- **URLs:** https://www.marginedge.com/ and https://www.marginedge.com/pricing/
- **Above the fold:** "AI runs the numbers. You run the restaurant." Invoice processing and food cost "in real time." "Trusted by 12,000+ restaurants."
- **Proof:** 12,000+ restaurants (vendor). Named quotes: Emily Bruno, Denizen's Brewing Co; Rob Gentry on the homepage and Ron Gentry, Co-Owner, Hello Monty, on the pricing page (same story, two first-name spellings — see conflict); Henry Borgeson, Roots Natural Kitchen. Integrations named: Toast, QuickBooks, 7shifts, Gordon Food Service, Ben E. Keith.
- **CTAs:** The pricing page offers the published plan and a phone number, 703-740-9749, for groups. Homepage pushes the product story and pricing transparency.
- **Pricing (VERIFIED):** "$350 per month, per location" on the homepage. Pricing page: $350 per location per month, or $3,780 billed annually, which they show as $315 per month (save $420). FAQ confirms monthly $350 and a 10% annual discount. Liquor Smart Scale +$150 per location per month (+$135 annual). SmartPrep FAQ: +$95 per location per month. Annual SmartPrep line on the page: $1,026 billed annually. Check: 95 × 12 × 0.9 = 1,026. Toast users: MarginEdge says Toast charges a pass-through API fee of 10% of subscription cost per location per month, and a Toast Restaurant Management Suite of $50 per location per month billed by Toast. Prices exclude sales tax and onboarding. Onboarding packages exist; the dollar amounts for Launch / Boost / Accelerate were **not** on the pricing HTML fetched (a third-party PDF snippet in search was not used).
- **Name conflict:** Homepage quote "Rob Gentry, Co-Owner Hello Monty." Pricing page "Ron Gentry, Co-Owner, Hello Monty, Chattanooga, TN." Same company, different given name. Stronger source for a citation is the pricing page because it adds a city. Recommended handling: do not quote this testimonial. If a human cites it later, use the pricing-page spelling and note the homepage spelling. Confidence: high that the pages disagree; low on which given name is correct. **NOT FOUND:** a primary source that resolves Rob versus Ron.
- **Older price conflict:** Secondary writeups (InvoiceExtractor, November 2026) say directory sites still quote $300 or $330, and that those are older. The vendor page on December 7, 2026 says $350. The vendor page is stronger. Recommended figure: $350 per location per month, or $315 equivalent if the shop prepays a year. Confidence: high.
- **Demo:** "Ask Tom, your AI assistant" is described, not offered as a public sandbox in the extract. Tom is a name, not a photographed person, in the text fetched.
- **Nav / pages:** Product areas (invoices, food cost, recipes, inventory, forecasting), pricing, FAQ, security overview link, integrations.
- **Tone:** "For restaurant people, by restaurant people." AI is the back office. People stay with guests. That sentence is close to our mission and safer than "AI runs your restaurant," which their headline also flirts with.
- **Accessibility / trust:** Flat price is the trust move. They also say AI is paired with people who review invoices, and that restaurant data is not used to train models (their FAQ). We have not audited that claim.
- **Steal:** One public monthly number per location, what it includes, and what a Toast shop pays extra.
- **Avoid:** "AI runs the numbers" as our headline. We do not run anyone's numbers yet. Also avoid naming an assistant in a way that sounds like an employee who closes the books.

### Deep 7 — Nory

- **URL:** https://www.nory.ai/
- **Above the fold:** "Profitability's secret ingredient." "The agentic AI restaurant operating system" that predicts demand, builds schedules, manages ordering and payroll, and keeps the P&L on track.
- **Proof:** "Rated Top Performer," a 4.8 badge, "Trusted by the best across America & Europe." Result tiles use "up to": forecast accuracy up to 97%, "100+ " hours saved, productivity up to 5%, food waste reduced up to 50%. Case quotes name Stephen Oladimeji (Tasty African Food), Morgan Evans (Pieminister), Paul Tanner (CUPP), with story-specific figures (for example forecast 98.5%, waste 75%). "Up to" is doing a lot of work. A Series B of $37M is stated on the page. Success-story index names Which Wich, Papa's Fish & Chips, Hampshire Pub Co, and others. These are vendor case studies.
- **CTAs:** The extract ends at "Want better margins?" A separate review (StockTap, November 27, 2026) says the pricing link goes to "book a chat." Treat that as secondary.
- **Pricing:** **NOT FOUND** on the homepage. No public price list was fetched from nory.ai. StockTap (November 27, 2026), a pub-operator blog, says Nory's ROI calculator uses £299 per site per month (€349 or $399) and that this is a calculator figure, not a price list. Food Business Apps (reviewed September 29–30, 2026) says quote-only, 12-month minimum, 90 days' notice. Those are secondary. Recommended figure for our planning: do not use £299 as Nory's price. Use "quote only" and, for a published band of back-office software, MarginEdge and MarketMan. Confidence: high that Nory did not show a price list on the page fetched; low on the calculator number.
- **Demo:** Not an in-page sandbox. Case studies and assistant names (Forecasting, Ordering, Invoicing, Scheduling, Compliance, Payroll).
- **Nav / pages:** Product by crew role, results, success stories, a US expansion note.
- **Tone:** Multi-site, "your best site, multiplied." Aimed at groups, not a single ice cream shop.
- **Accessibility / trust:** "Up to" should have a denominator. It does not, on the tiles. Named operators help. We should not copy the percentages.
- **Steal:** Assistants with jobs (ordering, invoicing), each described as help a person reviews. Nory still says the crew "acts." Our copy should stop at "suggests."
- **Avoid:** Waste-reduced-by-50% claims. Also avoid building the first page for a 100-site group. Our first reader is one shop.

### Deep 8 — MarketMan

- **URL:** https://www.marketman.com/
- **Above the fold:** "Restaurant Inventory Management Software for Cost Control & Efficiency." Inventory, invoicing, purchasing, recipe costing, and COGS "from one" platform. "Trusted by 15,000+ Restaurants Globally."
- **Proof:** 15,000+ restaurants, "100+ Manual Hours Saved," "5% Reduction in Food Cost," "98% Satisfied Customers," all vendor. The FAQ says restaurants "typically reduce COGS by 3–5%," which is a range, while the hero tile says 5%. Named operators include El Toro Loco, Lucky's / Lucky13, Bakery Lorraine, Cafe Crepe, and others. Quotes repeat on the page (the same soda-theft story appears twice).
- **Conflict:** Hero "5% Reduction in Food Cost" versus FAQ "typically reduce COGS by 3–5%." Same site, same day. The FAQ is stronger because it states a range and the word "typically." The hero is a rounded top of that range presented as a result. Recommended figure if anyone cites MarketMan: "vendor says typically 3–5% COGS," not "5%." Confidence: medium. It is still a vendor claim with no public method or sample in the extract. The Collective should not plan on 3–5% until our own shop measures a baseline.
- **CTAs:** "Schedule a demo," phone numbers for North America, UK, and Germany, sales@marketman.com.
- **Pricing (VERIFIED on the homepage):** Starter $249 per month (independents; includes 50 AI invoice scans and 1 vendor EDI). Growth $299 per month (unlimited invoice scanning, smart ordering). Enterprise from $449 (API, unlimited vendor EDI). Implementation "typically 2–4 weeks" for a single location is their claim.
- **Demo:** Demo is a sales call, not a public simulator.
- **Nav / pages:** Features, plans, integrations, FAQ, partner marketplace.
- **Tone:** Back-office, cost, mobile counts. Closer to our inventory job than Toast's front-of-house page.
- **Accessibility / trust:** Repeated testimonials and a 98% satisfaction figure without a source in the extract are the weak spots. The price table is the strong spot.
- **Steal:** A three-tier table only after we know what is in each tier. Until then, steal the honesty of "50 scans" as a limit, not the 5% tile.
- **Avoid:** "Nothing has been missing" theft anecdotes. We have not measured theft, and that story is a poor first impression for staff.

### Short 9 — 7shifts

- **URLs:** https://www.7shifts.com/ and https://www.7shifts.com/pricing
- **Promise:** "The platform behind great restaurant teams." Hire, train, schedule, pay, retain.
- **Proof:** "55K+ restaurants," "1.5 million restaurant pros," "1 in 10 restaurant workers," "$1B+ in payroll processed," Capterra 4.7. Named quotes from Mandy's, Fork & Fire, Toastique, gusto!
- **CTAs:** Trial, "No credit card required," 14-day Pro trial.
- **Pricing (VERIFIED):** Comp free, up to 15 employees, one location. Essentials $39.99 per month per location (up to 30 employees). Pro $79.99 (up to 60). Premium $134.99 (unlimited employees, 1–10 locations) plus payroll at $6 per employee paid if payroll runs through them. Annual billing "save 10%." "New customer pricing. Prices are subject to change." Homepage FAQ says there is a free plan and no lock-in for the ordinary monthly/annual choice. That matches the pricing page's Comp plan. Enterprise discounts are a conversation.
- **Demo:** The product is tried by signup, not by an anonymous simulator.
- **Steal:** A free or sample path that does not ask for a card, and a sentence about contracts.
- **Avoid:** Labor-cost-drop quotes (Fork & Fire's "20% drop") as if they were our forecast.

### Short 10 — Owner.com

- **URL:** https://www.owner.com/
- **Promise:** "The AI platform restaurants use to grow online discovery." A form: "Get my AI report," tied to picking a restaurant from a dropdown.
- **Proof:** Very heavy. "$192,000 sales growth in 30 days," "+$7M in direct online sales," and many more, each with an owner name. "4.8 across 1,000+ reviews." "Leader in Summer 2026." JSON-LD on the page is Organization and WebSite, without star ratings stuffed into the schema in the extract (the 4.8 is visible copy).
- **CTAs:** "Get my AI report," "Get a free demo."
- **Pricing:** **NOT FOUND** on the homepage. The model described in their own beliefs section is performance and giving up some visual control.
- **Demo:** The AI report form is interactive and looks live. It asks the visitor to select a real restaurant. That is a lead form, not a labeled demo.
- **Trust issue:** Extraordinary dollar outcomes stacked without, in the extract, the footnotes Toast uses (compensated, self-reported, results vary). Footer does include Privacy, Terms, Disclaimer, Accessibility. We have privacy notes only.
- **Steal:** An accessibility link in the footer, and schema.org for the site identity. Do not steal their outcome wall.
- **Avoid:** Publishing a customer dollar figure we cannot show the worksheet for.

### Short 11 — Square for restaurants

- **URL:** https://squareup.com/us/en/point-of-sale/restaurants
- **Promise:** "A flexible restaurant POS, made for the rush." Separate blocks for full service, bar, and quick service.
- **Proof:** Named operators (Charles Pan-Fried Chicken, L'Industrie Pizzeria, Scaffidi Restaurant Group, Little Rascal, Ghost Town Brewing). No giant location count in the extract.
- **CTAs:** Plan cards, upgrade links, contact sales over $250,000 a year in processing.
- **Pricing (VERIFIED on this page):** Square Free $0 per month per location. Square Plus $49 per month per location. Square Premium $149 per month per location. Square Pro is a conversation above $250k processed per year. "No locked-in contracts. Upgrade or cancel anytime." Hardware is not included. A 30-day Plus trial is described in the FAQ.
- **Demo:** None in-page. The page explains offline payments for up to 24 hours and the responsibility shift if a payment later declines. That caveat is a good pattern.
- **Steal:** "You can start without the hardware we sell," which for us means phone or paper before glasses.
- **Avoid:** Implying we replace Square. `docs/food_industry_operator.md` says we connect to the system the shop already uses.

### Short 12 — Intercom (Fin)

- **URL:** https://www.intercom.com/
- **Promise:** "A complete system for AI and human customer service." Fin is "the only helpdesk with a natively integrated AI Agent."
- **Proof:** "30,000+ leading brands." "Over 2,000 five-star reviews." Fin "averaging 76% " resolution "across 12,000+ customers." Quote from Isabel Larrow, Head of AI Support at Anthropic, "around 560,000 resolutions a month" at "about a 79% resolution rate." Vendor-reported.
- **CTAs:** "Start free trial," "View demo." "14 day free trial. No credit card required."
- **Pricing (VERIFIED on the page):** "$19 per seat/mo + $0.99 per outcome." Spending limits are part of the pitch.
- **How the assistant is shown:** Fin is a product name in the headline and in the UI story. The text extract does not describe a photoreal human portrait. The pattern is a named agent plus a measured job (resolution), with a human team still in the inbox.
- **Steal:** Trial without a card, a visible per-outcome price, and "human and AI in one system."
- **Avoid:** A resolution-rate badge. We have no resolved conversations to count.

### Short 13 — Notion

- **URL:** https://www.notion.com/
- **Promise:** "A shared brain for your team and agents."
- **Proof:** "The smartest teams already work this way" — logos were not in the text extract. A "91% fewer tokens" claim appears with Notion MCP. No method in the extract.
- **CTAs:** "Join the new way of working."
- **Pricing:** **NOT FOUND** on this homepage fetch.
- **Demo:** A strip of app icons (Finder, Safari, Notion, ChatGPT, Grok Bot). It is a composition, not a labeled sandbox.
- **Assistant presentation:** No named human character. The AI is "agents" using the team's context.
- **Steal:** One sentence about what the AI is missing without the shop's own records. That matches "upload the invoices" better than a generic chatbot.
- **Avoid:** "Shared brain." It sounds like we absorb the business. We should say "records a person can correct."

### Short 14 — Restaurant365

- **URL:** https://www.restaurant365.com/
- **Promise:** "#1 Rated Restaurant Management Software." "Your kitchen and your books, finally in the same conversation."
- **Proof:** "60,000+ restaurant locations." Tiles: "3% reduction in labor costs," "30 hours saved on back-office tasks," "4% reduction in food costs." No sample or method in the extract. "#1 Rated" has no rater named in the extract.
- **CTAs:** "Book a demo with your own numbers." Sales phone (949) 652-7800. Offices listed, including Irvine and Austin.
- **Pricing:** **NOT FOUND.**
- **Demo:** Sales demo using the prospect's numbers. Stronger than a fake dashboard, and not something we can offer until we have an onboarding process humans approve.
- **Steal:** "Book a demo with your own numbers" as a later-stage CTA, after a labeled sample exists.
- **Avoid:** "#1 rated" with no source. Rankings without the rater are noise.

### Short 15 — Supy

- **URL:** https://www.supy.io/
- **Promise:** "Smarter procurement, inventory, operations and intelligence." "Your restaurant team's best hire."
- **Proof:** "Trusted by 5,000+ restaurants in 50+ countries." A "25% food cost reduction" tile. Named groups (Tashas, Namo, MAMA'ESH, Shaka Cafes) with location counts. Blog dates include December 3, 2026. Ratings badges (4.9, 5.0) without the directory named in the first screen extract.
- **CTAs:** Product story, podcast, blog. A public price was **NOT FOUND**.
- **Demo:** Not a sandbox. Checklists "nothing is finished until a manager signs off" is the line worth keeping.
- **Audience:** Multi-branch. Explicitly "30 or 300 branches" in a quote. Useful as a later comparison, not as the first-page twin for one Utah shop.
- **Steal:** Manager sign-off before a step counts as done.
- **Avoid:** "Best hire." Ember is not a hire, not on payroll, and not a person.

### What the set has in common

The pages that feel trustworthy to a skeptical operator do four things: they name the job in the first line, they show a price or honestly say "book a call," they put a limit on the AI ("a person approves," "results vary," "up to"), and they do not use a fake photograph of a coworker. The pages that age badly stack "up to X%" tiles.

Named assistants in this set: MarginEdge's Tom (a name in prose), Nory's crew (job titles), Intercom's Fin (a product), Claude (a product that calls itself an artificial intelligence). None of the text fetched from those pages describes a hyper-realistic human portrait as the product.

---

## 2. Our current site

**Reviewed:** in-repo `website/` on December 7, 2026, at `main` commit `c5c4b33`, and the live GitHub Pages URL the same day. The live text matches the repo homepage, including the sentence that the Ember introduction is not a live conversation service. This branch then adds the changes listed at the end of this file. Those additions are not on the live site until a human merges and the Pages workflow deploys.

### Messaging

The required sentence was not present and not prominent. The ten-second promise was the `h1`: "A better future is built together." The lede is about people, ideas, and responsible technology. A shop owner cannot tell what they would buy, what it costs, or what happens Monday morning. That is a clear fail for the food-business audience, and a reasonable pass for a contributor who wants principles and a GitHub link.

The Ember section is careful: "not a live AI conversation service." The chat launcher contradicts the tone of that sentence. See orientation contradiction 2.

### Design and information architecture

What works: one page, a skip link, a sticky header, a dark amber system consistent with the Hive notes, sections for mission, principles, "what exists / being built / ahead," and a privacy link. Demos that already exist are marked "CONCEPT DEMONSTRATION."

What is confusing: three names (The Collective, Collective SI in the plan only, Collective Vision in the header). Nav items are Mission, The vision, Our principles, Take part. Ember is on the page and not in the nav. Nothing says "inventory" or "ice cream" or "for shops."

What is missing: pricing (correct to omit until an offer exists), proof (we have none; do not invent it), a shop path, a labeled product demo of a count, an about page with named humans (do not add biographies without their say), a contact path other than GitHub Issues, terms, and an accessibility statement.

### Accessibility (WCAG 2.2 AA)

Standard used: WCAG 2.2, W3C Recommendation, December 12, 2024, https://www.w3.org/TR/WCAG22/, accessed December 7, 2026. This is not a formal audit and not a conformance claim.

Contrast was calculated with the WCAG relative-luminance formula for pairs in `website/styles.css`:

| Pair | Ratio | AA normal text (4.5:1) |
|---|---|---|
| `#f2f0e9` on `#090b0e` (body) | 17.28 | pass |
| `#a3abb1` on `#090b0e` (section copy) | 8.46 | pass |
| `#929ba2` on `#090b0e` (status cards) | 6.97 | pass |
| `#78838a` on `#090b0e` (footnote, 11px) | 5.08 | pass |
| `#aab2b7` on `#0f1317` (guide copy) | 8.67 | pass |
| `#e7ad4f` on `#090b0e` (gold) | 9.84 | pass |
| `#f7d18a` on `#090b0e` | 13.55 | pass |
| `#17120b` on `#f7d18a` (skip link) | 12.81 | pass |

Passes observed in the markup: `lang="en"`, a skip link (`2.4.1` Bypass Blocks), one `h1` then `h2`s, image alts on the two portraits, chat input has a label (`ember-chat-sr` is clipped, not `display:none`), buttons have accessible names, tab pattern uses `role="tablist"` and arrow keys, portrait alts differ from each other but both say the image is Ember or an illustrated portrait.

Failures and risks:

- **Focus not obscured (2.4.11, AA, new in 2.2).** `.ember-guide` is `position:fixed; bottom:22px; right:24px; z-index:18`. `.ember-chat-launcher` is `position:fixed; bottom:24px; right:24px; z-index:30`. They occupy the same corner. The launcher paints on top of the card. A focused footer link can sit under that stack. This branch moves the launcher up while the card is open. It does not remove the card.
- **Target size (2.5.8, AA, 24×24 CSS pixels).** `.ember-dismiss` is a "×" at `font-size:19px` with no padding in the original rule. It is likely under 24px. This branch sets a 24px minimum.
- **Pause, stop, hide (2.2.2) and motion.** `styles.css` has `@media (prefers-reduced-motion: reduce)` that sets `scroll-behavior: auto` and `transition: none`. It does not set `animation: none`. Orbit and pulse motion can continue. Chat CSS does stop some Ember image and pulse animations. This branch adds `animation: none` under the same media query.
- **Small text.** Guide copy is 10px, and 9px at `max-width:480px`. Contrast passes. Readability for a busy owner does not. This branch raises that copy to 12px. Not a formal WCAG fail by itself.
- **Chat Escape.** Escape closes the nav menu and returns focus to the menu button. It does not close the chat. This branch closes the chat on Escape when the panel is open.
- **First chat sentence** did not say "I am an AI." The disclaimer below the form does ("AI can make mistakes"). Identity rules want the identification when relevant. This branch puts it in the first message.
- **SVG title plus `alt`.** When the SVG is used as an `<img>`, the `alt` is what matters. Alts are present. The launcher image uses `alt=""` because the button text names the control. That is appropriate.

Not fully tested: screen reader pass, 200% zoom, keyboard order on a phone, and contrast of text over the photographic JPEG (that file is not on this branch). A human accessibility pass is still required before anyone calls the site WCAG AA conformant. This document does not make that claim.

### Performance

**NOT MEASURED:** field LCP, INP, and CLS for the Pages URL. No PageSpeed run and no CrUX lookup were completed. Thresholds to use when a human measures, from web.dev "Web Vitals," last updated October 31, 2024, accessed December 7, 2026: LCP within 2.5 seconds, INP 200 milliseconds or less, CLS 0.1 or less, at the 75th percentile of page loads, mobile and desktop separate. Lighthouse lab data is not a substitute for field data. The page tells the reader to use field tools (CrUX, PageSpeed Insights, Search Console) and, if they add analytics, their own real-user monitoring.

Obvious risks in the current files, not a score:

- Google Fonts stylesheet in `<head>` (DM Sans and Space Grotesk) with `preconnect` and `display=swap`. It is render-blocking and a third-party request. Already disclosed on `privacy.html`.
- `ember.svg` is 3,965 bytes. Two portrait uses plus the chat uses are cheap.
- PR #52's JPEG is 316,390 bytes, about 80 times the SVG, at 864×1152. If it became the large Ember section image it would be a real LCP candidate. That is a reason not to drop it in unchanged.
- No other raster images on the homepage.
- Animations (blurred ambient orbs, orbits) are paint cost, small beside a 300 KB portrait.

How to measure later, without this session signing anyone up: a human opens PageSpeed Insights on the Pages URL, and Chrome DevTools Lighthouse locally. Putting the `web-vitals` script on the site would be a data collection change and needs the privacy review `website/README.md` already requires.

### SEO basics

Present: `<title>` "The Collective | Meet Ember," a meta description, Open Graph title and description, viewport, `lang`, one `h1`, section headings, alts on the portraits.

Absent before this branch: canonical link, structured data, XML sitemap, robots.txt, and any keyword alignment with shop owners. The meta description did not mention food businesses or the required sentence. The live URL is a GitHub project path. `website/README.md` says no custom domain is configured. A canonical pointing at the Pages URL is honest for the URL that is actually serving. It should change if humans pick a domain.

This branch adds a canonical to the Pages URL, a small `WebSite` JSON-LD block with no star rating and no fake address, and a longer meta description that includes the required sentence and says food-shop tools are not live. It does not add a sitemap file (a one-page site can wait; a human should submit Search Console only if they want that account).

Google's SEO starter guide (https://developers.google.com/search/docs/fundamentals/seo-starter-guide, accessed December 7, 2026) says there is no trick that ranks a site first, that changes can take weeks, and that titles, headings, and links should describe the page for people. Keyword stuffing "AI" would ignore that guide and attract the wrong visit.

### Mobile

Breakpoints in `styles.css` are 800px and 480px. The nav becomes a button-and-panel under 800px. The Ember feature stacks. The guide card shrinks but stays fixed, so on a phone it covers a strip of whatever section is at the bottom. That is the main mobile defect. This session's browser check is recorded in `WEBSITE_CHANGE_NOTES.md` after the edits. A formal device lab was not used.

### Privacy and legal pages

`website/privacy.html` exists. It says the site is static, has no accounts, newsletter, contact form, or first-party analytics, names GitHub Pages and Google Fonts, and says the page must be updated before forms, accounts, or analytics launch. It does not mention the Ember chat panel.

Missing: terms of use, an accessibility statement, a cookie policy (nothing to declare beyond the third parties already named, unless analytics arrives), a contact method that is not GitHub, and any mention of what a future model provider would do with a chat message.

This is not legal advice. A human legal review should look at: chat before it is pointed at a model, any analytics snippet, health-support wording already on the page ("Health-supporting tools" is framed as exploration with consent and qualified oversight, which is the right posture), claims about food safety or inventory accuracy, and the ownership conflict already in `docs/OPEN_QUESTIONS_AND_DECISIONS.md` before anyone puts a legal entity name in the footer. The footer says "THE COLLECTIVE" and a year. It does not name a company type or a state. Leave that until humans supply it.

### Ember chat

Introduced three ways: a fixed card ("Meet Ember," dismissible), a section (`#ember`) that says she is not a live service, and a launcher ("Talk with Ember") whose panel says "THE COLLECTIVE AI GUIDE," greets the visitor, and shows "AI can make mistakes." The launcher is created in JavaScript for every page that loads `script.js` (the homepage, not the privacy page).

It is partly labeled as AI (header and disclaimer) and partly as a person-like guide ("a little more human"). It is not labeled a demo. With an empty API URL it is a non-sending form plus a status line that appears only after submit: "Ember is built, but the secure AI service still needs its hosting URL configured." A visitor can read "Talk with Ember" as a product that is on.

What it can be read as promising: answers about the mission. The system prompt and boundaries say she must not claim unverified integrations. The widget itself does not promise inventory accuracy. The risk is implied presence, not a wild claim in the greeting.

Start: the launcher button. Dismiss the card: the × button (mouse). Dismiss the chat: the close button. Escape did not close the chat before this branch.

### Demos

The workflow tabs are labeled "CONCEPT DEMONSTRATION" and "Illustrative only." They do not connect to a system. Good.

The chat is the interactive feature that is not clearly a demo. This branch labels the unconnected state on the launcher ("AI · not connected") and in the first message. When a human later sets `EMBER_API_URL`, that label must change and the privacy page must change in the same release. The script branches on whether the URL is empty so a configured service does not claim to be disconnected.

---

## 3. Ember's visual identity and PR #52

### Current art

`website/ember.svg` is a flat illustration, viewBox 640×760, 3,965 bytes. Amber and black, geometric hair and suit, gold hexagons on the forehead and chest, amber eyes, a dark background with faint hex outlines. The file's own title is "Ember, The Collective AI." It reads as a drawing at every size, including the 34px launcher circle. Page alts: "Illustrated portrait representing Ember, the Collective AI" and "Ember, the digital guide for The Collective." The second alt is weaker because it omits "illustrated."

### Proposed art

Described from the file at PR head `83639f15`, not copied onto this branch. Hyper-realistic 3D render, 864×1152, 316,390 bytes. Same palette and emblems: amber eyes, forehead hex, chest hex, black and copper suit, dark hex background. Hair and skin are rendered with photographic detail. At card size, with the current CSS `object-position: 50% 18%`, the crop is the face. The chest hex, which is the clearest "this is a suit, not a person in a photo" signal, can fall out of the small card. At 34px in the launcher the hexagons will not read, and the image will look like a tiny photograph of a woman. PR #52 does not change the launcher, so the site would show two different Embers.

The PR title says the figure is approved. The body asks James to approve it and says `IDENTITY.md` still names the SVG. Zero reviews were on the pull request when this session read it. Robbie's instruction for this task is that James and Robbie both sign off on visual identity. Neither signature is in the PR.

### Against the persona and against other products

`IDENTITY.md`: she/her in brand storytelling; the system must not imply Ember is human; identify as AI; do not claim to be a human; canonical asset is the SVG until a different portrait is explicitly approved; reuse that asset for portraits, launcher, and header.

The SVG complies. The JPEG, without a adjacent "this is a render, not a photograph" line, does not comply with the "must not imply that Ember is human" rule. The hexagons help on a large view. They fail at launcher size.

Comparable named assistants in the teardowns (Claude, Fin, Tom, Nory's crew) are names and product UI, not photographic people. Our own site plan asks for a futuristic theme. A drawing with ember-colored emblems already does that. A portrait that could be a staff photo does something the persona forbids and the comparison set does not require.

### Trust, access, performance

- **Trust:** A shop owner who thinks Ember is a Collective employee will feel misled the moment the chat says it is an AI, or worse, will not notice. Food businesses are wary of vendors pretending a person is behind the screen.
- **Accessibility:** Alt text must say it is a render of an AI, not a photo. The PR says alts were updated; this session did not need the new strings to make the recommendation, and did not copy them. Any future alt that says only "Ember" is too thin for a photoreal image (WCAG 1.1.1: the text alternative needs the information the image conveys, including that it is not a photograph of a customer or employee).
- **Performance:** 4 KB SVG versus 316 KB JPEG. Two large slots would add about 0.6 MB if the browser does not cache aggressively. On a phone on a shop's Wi-Fi, that is a self-inflicted LCP risk for no information the SVG does not already carry (identity, palette, emblems).
- **Inconsistency:** Two portraits on the page and a third face in the chat is an identity bug, not a phased rollout. `IDENTITY.md` says one asset everywhere.

### Recommendation

**OPINION. Confidence: medium-high on "do not merge this PR as it stands." Medium on "never use a 3D portrait."**

Path: **keep `ember.svg` everywhere.** Do not adopt PR #52 as proposed. A revised portrait can be proposed later only after the revisions below, and only with both signatures.

Revisions that would have to be true before a 3D file replaces the SVG:

1. Written approval from James Robert Berry and from Robbie, recorded in `docs/OPEN_QUESTIONS_AND_DECISIONS.md`.
2. One asset (or a matched pair: a simple mark for under 48px, a larger portrait for the section), used in the card, the section, the launcher, and the header. No split identity.
3. Alt text and a visible caption: rendered AI guide, not a photograph of a person.
4. File small enough that it is not the performance story. A target under 80 KB for the large slot is a judgment, not a standard. 316 KB fails that judgment. SVG stays the fallback.
5. The face still reads as not-a-photo at launcher size, or the launcher does not use the face.
6. `IDENTITY.md` updated in the same change, after approval, not before.

**Red team.** The strongest case for the JPEG: Robbie asked for a hyper-realistic Ember, the emblems preserve the amber/black system, a drawing can look unfinished next to Toast and Owner, and a memorable face is how some brands get remembered. The SVG is rough (flat gradients, a single path language). If a side-by-side test with shop owners showed they call the JPEG "a drawing of an AI" and not "a photo of a woman," and the file were compressed, and both humans signed, the recommendation should change. What would not change it: the PR title already saying "approved," or a contributor merging it to be helpful.

This branch does not add `ember-3d.jpg` and does not point any `<img>` at it.

---

## 4. Audiences

| Audience | Must see in 10 seconds | Proof they need | Primary CTA | Does the current site serve them? |
|---|---|---|---|---|
| Shop owners | A count they can trust, a person still confirms it, it is not live yet | A real shop's before/after, later. Until then, a labeled sample and a plain status | Try the sample, then talk to a human | No, before this branch. The hero is a movement statement. This branch adds one honest line and a section. Still no sales proof, by design. |
| Franchisees | Same offer across sites, and who signs the number | Multi-site method, which we do not have | Same as owners, plus "not built for 100 sites yet" | No. Nory and Supy speak to them. We should not pretend to, yet. |
| Partners (POS, suppliers, accountants) | We connect to records the shop already has. Read-only first | A named integration that has been tested | Read the repo / wait for a named pilot system | Barely. "Work & industry" is generic. Square is named in internal docs, not as a live connector on the site. Do not add the logo. |
| Contributors | Principles, what exists, how to comment, Ember is an AI with limits | The repo and the decision register | GitHub Issues | Yes. This is the audience the current page actually serves. |
| Investors | What the offer is, what is built, what is not, who decides | Evidence of one shop, not a TAM slide on this page | A conversation with James or Robbie, not a web form this session | No. There is no offer, no number, no use of funds. Do not add an investor page until humans want one. Track 2 and Track 7 own the market and the model. |

Forgotten audience: the person on the floor who will tap the phone during a rush. They need a five-second version ("confirm the count") more than a manifesto. The sample demo is aimed at the owner. A staff-sized screen is future work in the apps, not this website.

Also thin: a visitor who arrives from a health, education, or accessibility interest. Those cards exist and correctly say they are exploration. Do not expand them in this track.

---

## 5. Deliverables

### Site map

**Current (one HTML page plus privacy):**

- Home `#home`
- Ember `#ember` (not in the nav)
- Mission `#mission`
- Vision / platform `#platform`
- Concept demos `#approach`
- Principles `#principles`
- Build status `#build`
- Join `#join` / `#participate`
- Privacy `privacy.html`

**Proposed (this branch implements the starred rows; the rest wait):**

- Home, with the required sentence and a one-line shop status. *Implemented.*
- Nav links to Ember and For shops. *Implemented.*
- For shops `#shops`. *Implemented.*
- Sample count demo `#count-demo`, labeled DEMO. *Implemented.*
- Ember section, plus a line that she is an AI. *Implemented as an added paragraph. Existing sentences kept.*
- Privacy note for the chat panel. *Implemented.*
- Principles, build status, join. Unchanged.
- Later, not in this PR: a real pilot page, a pricing page, terms, accessibility statement, about with names humans approve, a contact path that is not only GitHub, a blog or notes page for the content calendar, Search Console, a custom domain.

Nothing in the current map was removed.

### Page-by-page spec

**Home.** Purpose: say who The Collective is, and that a shop offer is in progress. Headline stays "A better future is built together." Required sentence sits above it, exact wording. Module: hero, shop status line, existing sections, new shop section, new demo. Primary CTA for contributors remains the mission / GitHub path. Primary CTA for a shop owner is "Try the sample demo." Proof: none. Copy source: existing homepage plus `docs/food_industry_operator.md` and `docs/vision_and_problems.md`, hedged.

**For shops (section).** Purpose: tell an owner the job without selling a live product. Headline: "Know what is on hand. A person still signs it." Modules: three cards (the job, phone-first, proof later), CTA to the demo and to GitHub. No price. No savings.

**Sample demo.** Purpose: show prior quantity, delta, new quantity, and a confirm state, with fictional data. Headline makes the word DEMO unavoidable. No file upload in this version. A file input would imply we read a visitor's invoice. The concept for a later demo is below.

**Ember.** Purpose: introduce an AI guide and not a coworker. Existing copy stays. Added line: she is an AI, the portrait is an illustration. Chat: first message identifies as AI; if the URL is empty, says the message is not sent.

**Privacy.** Purpose: say what the static site does. Added: Ember chat behavior while the URL is empty, and a requirement to update the page before a service is connected.

**Join.** Unchanged. GitHub Issues remains the participation path. Do not add a mailing list in this PR (`website/README.md` forbids a signup backend).

### Messaging and copy drafts

Required, exact, on the home hero:

> Collective SI is the Future and you can help build it today.

Shop status under the existing lede:

> For food businesses: an inventory workflow a person can confirm is in progress. It is not a live service, and glasses are optional.

Shop section headline:

> Know what is on hand. A person still signs it.

Supporting lines actually placed on the branch are in `website/index.html`. Intent:

- The job is a count tied to purchases, waste, and sales, that a person can stand behind.
- A phone or a typed count is enough to begin. Glasses are one later way to walk the shop.
- Savings and accuracy stay off the page until a real shop measurement is written down.

Lines that would over-claim, and the hedge:

| Do not publish | Why | Use instead |
|---|---|---|
| "Ember runs your shop" | She does not. Persona and boundaries forbid autonomous action. | "Ember is an AI guide. She does not change stock." |
| "AI runs the numbers. You run the restaurant." | MarginEdge can say this. We have no invoices flowing. | "A person still signs the number." |
| "Save 5% on food cost" or "100 hours back" | Vendor marketing from MarketMan, Nory, R365. Not our measurement. | "We will publish a before-and-after only after one shop's own count." |
| "189,000 locations" style proof | We have no customer count. | Omit. "Starting with one ice cream shop" is the true scope in `docs/vision_and_problems.md`. |
| "Glasses ding when something is wrong" | Founder idea in the research prompt. Not verified on hardware. | Leave it out of the site until a test log exists. |
| "The last inventory is already loaded" | Same. Hypothesis. | Demo copy can show a sample prior quantity and call it sample data. |
| "Make the vision feel a little more human" as the only Ember line | Collides with "not a person." | Keep the sentence (it is existing copy). Add "Ember is an AI, not a person." |

Brand line already in `IDENTITY.md`, available when humans want it: "Together, we are The Collective." Not required on the hero. Not a replacement for the Collective SI sentence.

### Interactive demo concept

**Shipped on this branch:** a sample runner. Fictional shop name "North Bench Creamery." Three lines (vanilla base, whole milk, paper cups) with a prior quantity. A button applies the sample invoice as a suggestion: prior, delta, would-be quantity, status "Suggested. A person must confirm before any record changes." Reset restores the unconfirmed state. No network request. No file read. Banner: DEMO, fictional, nothing uploaded.

**Later concept, not built:** "Drop a sample invoice and watch the suggestion update." Constraints: only a built-in PDF or a generated image we own; if a visitor selects their own file, the page must refuse it in the browser and say so; never send the file to a model; show confidence and the lines the parser was unsure about; the confirm button is visibly disabled and labeled "Confirmation is not available in this demo." Data allowed: invented SKUs, or a synthetic invoice checked into the repo. Never a real shop's invoice, even a friendly one, until that shop's owner agrees in writing and a human reviews the privacy effect.

The existing three tabs stay labeled concept demonstrations.

### SEO keyword plan

Aim at people who already run a food shop, and at contributors. Do not bid or write for generic "AI" traffic.

Primary themes, as page language, not as a hidden keyword list:

- inventory count for an ice cream shop, smoothie shop, or small restaurant
- invoice and on-hand quantity, with a person confirming
- back office help that does not replace the POS (Square and Toast are systems we might read, not brands we should rank against with empty pages)
- Collective SI, The Collective, Ember AI guide

Pages that would earn those themes later: the shop section (started), a pilot note after the Utah shop agrees to be named, a "how a count is confirmed" note. Do not create doorway pages for "AI restaurant software" while the product is unlaunched. Google's starter guide says to write for people and expect weeks before any effect.

On-page now: the shop `h2`, the demo heading, the meta description, and the required sentence. Title left as "The Collective | Meet Ember" so the existing brand line stays. A human can change the title when the lead name is decided (decision D-WEB-2).

Local intent (Utah, ice cream) should not go on the public site until the pilot shop agrees to be identified. `docs/vision_and_problems.md` names a Utah ice cream parlor as the problem context. The website copy on this branch says "one ice cream shop" and does not name a business.

### Content calendar (90 days)

Assumes a small team and no new channel signup. Publishing is a pull request to `website/` or a dated note in `docs/`, not a blog platform. Owner: a human to assign. Suggested cadence is one public change a month, plus internal notes.

| When | Piece | Where | Rule |
|---|---|---|---|
| Week of Dec 7, 2026 | This spec and the additive homepage | This PR | Do not merge the portrait with it |
| December | James and Robbie decide the portrait and the lead name | Decision register | No new visual asset until then |
| January 2027 | One "what a confirmed count contains" note: prior, receipt, waste, sold, ending, who signed | `docs/` first, site only if still accurate | No percentages |
| February 2027 | Privacy and terms pass if chat might be connected | `privacy.html` plus a terms draft humans write | No model key in the repo |
| March 2027 | If the pilot shop has a measured count time, one paragraph with their permission | Site status section | Their words, their number, or nothing |

If a month has no verified fact, publish nothing. A quiet quarter is better than a fake cadence.

The date line above says January 2027 because today is December 7, 2026. A 90-day window runs into March 2027.

### Analytics plan

Measure only what a human will use:

- Does the shop section get reached (`#shops`, `#count-demo`)?
- Does anyone run the sample and reset it?
- Does anyone open the chat and hit the not-connected state?
- Does anyone follow the GitHub CTA?

Do not measure until the privacy page names the tool. `website/README.md` already forbids analytics scripts without a privacy review.

Tools that need a human to sign up (this session did not):

- Google Search Console, to see queries once a domain or the Pages property is verified.
- PageSpeed Insights is a public page a human can open with no account; the API key is a signup, skip it.
- Plausible, Fathom, or Cloudflare Web Analytics if they want counts without an ad network. A human creates the account and the privacy sentence.
- Google Analytics is a worse default here because the privacy page would get longer and the audience is small. Not recommended. Opinion, medium.

No tool is installed on this branch.

### Build backlog

**Now (this branch):** required sentence; shop section; labeled sample demo; Ember identified as AI; chat honesty when the URL is empty; privacy paragraph; launcher moved off the card; 24px dismiss target; reduced-motion animations; focus outline; canonical and minimal JSON-LD. Portrait work is not in this list.

**Next (after human decisions, separate PRs):**

- Portrait: blocked on D-WEB-1. Do not start from PR #52's file unless they explicitly choose "revise and resubmit."
- Lead name and title tag (D-WEB-2).
- Terms and accessibility statement drafts for legal review (D-WEB-4).
- If they connect Ember: hosting, origin allowlist, privacy rewrite, and a test from the deployed URL. Out of scope here. See `Ember/architecture/BOUNDARIES.md`.
- Staff-sized "confirm the count" is app work, not the marketing page.

**Later:**

- Custom domain and a new canonical.
- A pilot story with permission.
- A public price, only after the offer exists.
- Invoice-file demo that refuses visitor files.
- Search Console and a chosen analytics tool.
- Content notes from the calendar.
- Multi-location pages. Not until one shop is real.

**Blocked:** Ember portrait / PR #52. Owner: James and Robbie. No contributor merges it from this work.

### What this branch changed

Additive edits, reviewed in `WEBSITE_CHANGE_NOTES.md`:

- `website/index.html` — required sentence, shop status line, nav links, shop section, demo section, Ember AI paragraph, canonical, JSON-LD, extended description. No existing section removed. `ember.svg` remains the only Ember image.
- `website/script.js` — sample demo behavior; chat introduction depends on whether a service URL exists; Escape closes chat; launcher note when not connected. `ember.svg` paths unchanged.
- `website/styles.css` — appended rules for the new sections, focus, motion, guide type size, launcher offset. The original minified block is intact.
- `website/ember-chat.css` — launcher note style.
- `website/privacy.html` — Ember chat section.

Not changed: `website/ember.svg`, `website/ember-chat-config.js` (still an empty URL), persona files, PR #52's branch.

---

## Added questions

Five questions the prompt did not list, answered here. Owners are humans.

**A1. Which public name leads?** The Collective, Collective SI, and Collective Vision are all real in the repo. The required sentence uses Collective SI. The header uses Collective Vision. The title uses The Collective. **ASSUMPTION:** visitors will think these are three products. Recommendation: keep all three visible, and have humans pick the one that leads the shop section. Opinion, medium. Evidence that would change it: James and Robbie say they are synonyms and pick one lockup.

**A2. Should the homepage become a restaurant-software site?** **OPINION, medium:** no. The website plan's scope is wider than inventory, and the preservation rule forbids silently replacing it. A shop path on the same page is the additive answer. A separate URL can come later if the shop offer needs a quieter page than the movement hero. Red team: a shop owner who lands on a manifesto may leave before `#shops`. The hero status line is the mitigation. If a test with one owner shows they still cannot say what we sell, split the URL.

**A3. When is the chat allowed to send a message?** Not until `Ember/architecture/BOUNDARIES.md` phase-2 checks are done and the privacy page is updated in the same change. **VERIFIED** that the URL is empty today. The widget can stay as a clearly not-connected panel.

**A4. What may we say about the Utah shop?** The problem docs describe a Utah ice cream parlor. The public site should not name it, show its invoices, or imply it is a customer until the owner agrees. **ASSUMPTION:** they have not agreed to be a public reference, because no such approval is in the decision register. NOT FOUND: a written publicity consent.

**A5. Is a photoreal mascot ever right for a back-office tool?** **OPINION, medium:** not as the default. The comparison set does the job with names and UI. A stylized 3D render can still fit the futuristic art direction if it cannot be mistaken for a staff photo at 34px. The current JPEG does not pass that test. A drawing system we already have is enough for this stage.

Two spillover notes, not extra tracks: hardware "ding" behavior belongs in Track 4; pricing the operator service belongs in Track 7. Both are listed in `PROGRESS.md`.

---

## So what for The Collective

**Do this next, in order.**

1. Read PR #52 and this recommendation. Leave #52 unmerged unless both of you sign a revised portrait. The site on this branch keeps the SVG.
2. Review this branch's homepage in a browser: required sentence, shop section, sample demo, chat label. Merge only if the hedges still feel true.
3. Assign a human to the decision list. The blocking ones are the portrait, the lead name, and whether a shop path on the movement site is acceptable.
4. Do not publish savings, customer counts, or "Ember runs the shop."
5. Do not connect the chat URL until the privacy page and the boundary checklist move together.
6. When one real count exists, write the number with the shop's permission. That single paragraph will do more than another marketing pass.

**What would change my mind**

- On the portrait: both signatures, a file that still looks like an AI at launcher size, one asset everywhere, and a caption. Or a user test that shows shop owners are not mistaking the JPEG for a person.
- On the split homepage: an owner session where the hero line is not enough and they cannot find the offer. Then a separate shop URL is worth it.
- On withholding all numbers: a measured baseline from the pilot (minutes per count, not a copied 5% food-cost claim).
- On leaving pricing off: a real offer James and Robbie are ready to say out loud. The comparable band ($0–$350 per location per month for adjacent tools, with heavy footnotes) is context for that conversation, not a price for us.

**Red team of the whole spec.** A skeptical designer will say the page is still a long manifesto with a demo bolted on, and that the visual system (tiny labels, fixed widgets, Google Fonts) needs a real pass. They are right that this branch is not a redesign. A skeptical investor will say there is no market number and no price. That is intentional; Tracks 2 and 7 are not done, and inventing them on the homepage would be worse. A skeptical operator will say "call me when it posts a count I can sign." The sample demo is there so they can see the shape of that count without being told it already works.

The site wins if a visitor can repeat one true sentence: Collective SI is something they can help build, the shop tool is not live, a person confirms the number, and Ember is an AI whose picture is still the drawing.
