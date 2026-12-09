# Repo orientation — omni1 Track 9

**Purpose:** Record what this session found in the repository and in PR #52 before the teardowns, including gaps and contradictions.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high for file paths, PR state, and quoted repo lines. Medium where a status doc is older than the code it describes.
**Related documents:** `09_website_teardown_and_spec.md`, `DECISIONS_FOR_HUMANS.md`, `docs/PROJECT_INDEX.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/collective_si_website_plan.md`, `Ember/README.md`, `Ember/persona/IDENTITY.md`

## What I found in the repo

Read on December 7, 2026, from `main` at `c5c4b33f02243d9393271ab98995f05d53481da8`, then continued on `ai/grok/omni1-research`.

The public site lives in `website/`. It is a static page (`index.html`, `styles.css`, `script.js`, `privacy.html`, `ember.svg`, `ember-chat.css`, `ember-chat-config.js`). GitHub Actions (`.github/workflows/pages.yml`) parses `website/index.html` and runs `node --check website/script.js` on pull requests. A push to `main` that touches `website/**` can deploy the `website/` directory to GitHub Pages. This session did not deploy anything.

The live Pages URL responded on December 7, 2026: `https://thecollectivemind364.github.io/Vision-Eyesight/`. The fetched copy matches the in-repo homepage, including the Ember paragraph that says the introduction is not a live AI conversation service. The required sentence from `docs/collective_si_website_plan.md` is not on that page.

Ember's canonical portrait, until a replacement is explicitly approved, is `website/ember.svg`. That rule is in `Ember/persona/IDENTITY.md` and `Ember/README.md`. The site uses that SVG in four places: the dismissible Meet Ember card, the Ember section, the chat launcher, and the chat header (`website/index.html`, `website/script.js`).

`website/ember-chat-config.js` sets `window.EMBER_API_URL` to an empty string. The chat script tells the visitor the hosting URL is not configured and does not send the message. `Ember/architecture/BOUNDARIES.md` says the website assistant is a scaffold and must not be called live until deployment, privacy, rate limits, and tests are verified.

`docs/food_industry_operator.md` (November 30, 2026) says The Collective sells an ongoing service to food businesses, glasses are optional, and the customer pays for the outcome. `docs/vision_and_problems.md` is the ice-cream-shop problem statement. `docs/PLATFORM_DECISION.md` (December 2, 2026, Robbie and James) says iOS and Android both continue, with iOS first for the first physical glasses test.

`docs/research/` did not exist before this folder. Earlier research sits under `docs/glasses_inventory/research/` (round 1 from Claude, ChatGPT, and Grok). Those files are about glasses and inventory, not the website. No other contributor has filed omni1 Track 9, so no consolidation file was written.

`apps/collective-vision-android/README.md` and `apps/collective-vision-ios/README.md` describe in-progress apps. The Android note claims a debug APK installed on a phone. The iOS note says the glasses adapter is still simulated. This track did not re-test either app. The website must not talk as if those claims are a live shop product.

## PR #52, factual status

- URL: https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/52
- Title: "Update Ember to approved hyper-realistic 3D figure for Collective Overview"
- State on December 7, 2026: **open, not merged, not draft**. `merged` is false. `mergeable` is true. `comments` and `review_comments` are 0. No requested reviewers were listed on the pull request object.
- Opened: 2026-12-07T05:28:58Z. Head: `ai/grok/ember-hyperrealistic-3d` at `83639f15ee306cdbc8c17cdaa7453693c11af5bf`. Base: `main`.
- The word "approved" is in the title. The body says James Robert Berry should review and approve before merge, and that the pull request will not be merged from that change. Those two statements disagree. The body is the accurate status: approval is still requested.
- Net diff described by the pull request: add `website/ember-3d.jpg`; change two `<img>` tags in `website/index.html` (the Meet Ember card and the Ember section). `website/ember.svg`, `website/script.js`, and `Ember/persona/IDENTITY.md` stay as on `main`. The chat launcher and header would still use the SVG.
- This session downloaded the JPEG from that commit only to inspect it. It was not copied onto this branch. Bytes: 316,390. Dimensions: 864×1152. SHA-256: `289d78b41714dcfefc205293fd97b73bfc3102425da5859848bf2475bea95719`, matching the hash written in the PR body.
- The picture is a front-facing, hyper-realistic 3D portrait: long dark hair with amber rim light, amber eyes, a glowing hexagon on the forehead, a black suit with copper-gold trim, and a glowing hexagon on the chest, on a dark field with faint hexagons. It can be mistaken for a photograph of a person. The SVG it would replace is a flat illustrated portrait in the same amber/black palette, with the same two hex emblems, and its own `<title>` calls Ember "The Collective AI."

Robbie's instruction for this session: James Robert Berry and Robbie both sign off on Ember's visual identity. PR #52 asks only for James. The portrait is not approved.

## Gaps

- The required homepage sentence is in the plan and not on the site.
- No pricing, proof, shop-owner offer, contact form, terms page, or accessibility statement.
- No custom domain (`website/README.md`).
- No field Core Web Vitals measurement for the Pages URL in this session.
- `docs/PROJECT_INDEX.md` maturity snapshot (reviewed 2026-11-29) says application source, mobile app, and a deployment pipeline were not identified. The tree now has `apps/`, `website/`, and `.github/workflows/pages.yml`. The old snapshot was left in place. A dated addendum points here.
- Ember's approved public brief (`Ember/knowledge/COLLECTIVE_PUBLIC.md`, review date 2026-12-06) does not contain the required Collective SI sentence and does not describe a food-shop offer.

## Contradictions preserved, not settled

1. **Who the site is for.** `docs/collective_si_website_plan.md` asks for a broad introduction to AI across life, work, education, accessibility, health-support, and industry, plus one exact sentence. `docs/food_industry_operator.md` says the business is an ongoing operator service for food shops and that glasses are not the product. The live homepage follows the broad vision and does not mention the shop offer.
2. **Ember is and is not a conversation.** `website/index.html` says the introduction is "not a live AI conversation service." `website/script.js` adds a "Talk with Ember" panel whose first line invites a conversation. The empty API URL stops the send. A visitor can still read the button as a working product.
3. **Human warmth versus "not a person."** The Ember section says she helps "make the vision feel a little more human." `Ember/persona/IDENTITY.md` says the system must not imply that Ember is human, and that she must identify as an AI.
4. **Portrait authority.** `IDENTITY.md` says keep `ember.svg` until a different portrait is explicitly approved. PR #52's title says the 3D figure is approved. The PR body says it is waiting on James. This session's owner instruction says James and Robbie both sign off. The SVG remains the asset this branch uses.
5. **Ownership language elsewhere.** `docs/OPEN_QUESTIONS_AND_DECISIONS.md` section 1 is still open: README, `docs/notes.txt`, and the healthcare note do not use the same ownership wording. This track does not pick a winner. Visual-identity sign-off is recorded as Robbie's stated process rule for Ember art, not as a ruling on legal ownership.
6. **Chat storage.** `Ember/knowledge/COLLECTIVE_PUBLIC.md` says visitor conversations are not stored by the Ember service. `Ember/architecture/BOUNDARIES.md` says that has to be verified before the service is treated as production, and that browser-session history is the current expectation. The website keeps an in-memory history and would POST it if a URL were set.

## Where this track disagrees with the current site

The site is careful about not claiming live integrations. That caution should stay. It is not yet careful about the required sentence, about telling a shop owner what the offer is, or about making the chat widget match the "not live" sentence. Those are the changes this branch starts. It does not replace the movement homepage with a restaurant-software clone.

# Repo orientation — omni1, Grok

**Title:** What was already in the repository before this pricing pass  
**Purpose:** Record what Track 3 built on, and what it did not resolve.  
**Status:** research  
**Contributor:** Grok  
**Date:** 2026-12-07  
**Confidence summary:** High on the documents named below, because they were read. Not a full audit of application code.  
**Related documents:** `AGENTS.md`, `CLAUDE.md`, `docs/PROJECT_INDEX.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/food_industry_operator.md`, `docs/vision_and_problems.md`, `docs/manufacturing_distribution_ai_hub.md`, `docs/PLATFORM_DECISION.md`

## What this track is allowed to assume

`docs/food_industry_operator.md` (30 November 2026, Grok, from Robert's correction) is the product direction this pricing work uses. The Collective sells an ongoing service. Inventory has to match the shop, tie to purchases, waste, and sales, and end in a statement a human can stand behind. Glasses are one way to capture a count. A phone is another. The customer is not paying for the device.

`AGENTS.md` says a count is a suggestion until a person confirms it, and that stock is never changed silently. The competitor recommendations in `03_competitive_teardown.md` treat the human approval as the thing worth charging for. They do not treat a camera estimate as the books.

`docs/manufacturing_distribution_ai_hub.md` is a concept for a plant and a distribution center. It is not a priced offer and it is not the ice cream shop. Tier 3 in the teardown is a hypothesis next to that document, not an implementation of it.

`docs/vision_and_problems.md` still frames the inspiring picture around glasses and a first visual estimate. That document is preserved. This track does not agree that glasses are the product. The disagreement is already written in `docs/food_industry_operator.md`. Both stay.

## Gaps and contradictions noticed, not settled

- **Ownership.** `docs/OPEN_QUESTIONS_AND_DECISIONS.md` section 1 is still open. README language and `docs/notes.txt` do not agree. This research does not pick an owner. "Robbie" in the task is the person who asked for competitor prices. That request is not a legal role.
- **Maturity snapshot.** `docs/PROJECT_INDEX.md` section 6, dated 2026-11-29, says application source code and a mobile app were not identified. Later files in `docs/` (for example `docs/collective_vision_android_mvp.md` and the December 2026 status notes in the index listing) describe app work. The snapshot was not rewritten. An addendum points at this research folder instead.
- **No `docs/research/` tree existed** at the start of this session. This folder is new. It does not replace `docs/glasses_inventory/`.
- **Pilot economics are missing.** The repo does not say what the Utah shop already pays for Square, QuickBooks, or a bookkeeper. That number would move the Tier 1 recommendation more than another software page.
- **Platform choice is still open.** `docs/PLATFORM_DECISION.md` and section 6 of the decision register were not re-litigated. Pricing does not pick a database or a model vendor.

## What was skimmed and what was not reread line by line

Read for this track: `AGENTS.md`, `CLAUDE.md`, the research prompt, `docs/PROJECT_INDEX.md`, `docs/OPEN_QUESTIONS_AND_DECISIONS.md`, `docs/food_industry_operator.md`, `docs/vision_and_problems.md` (through the technical direction), `docs/manufacturing_distribution_ai_hub.md` (through the pilot sequence).

Not reread in full, because this session is Track 3 and not a hardware or website pass: the glasses research rounds under `docs/glasses_inventory/`, Ember architecture, and the Hive protocol set. They remain the sources for those topics. Nothing in them was deleted or corrected.
