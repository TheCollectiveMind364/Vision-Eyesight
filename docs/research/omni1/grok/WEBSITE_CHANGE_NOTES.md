# Website change notes — December 7, 2026

**Purpose:** Record what this branch changed on the public site and how it was checked.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high for the file list and for the browser checks described below. Those checks were on a local preview, not on the live GitHub Pages site. This branch does not deploy.
**Related documents:** `09_website_teardown_and_spec.md`, `website/index.html`, `website/script.js`, `.github/workflows/pages.yml`

## What changed

No existing section, sentence, or image was removed. `website/ember.svg` is still the only Ember image the site requests. `ember-3d.jpg` is not in this branch.

- `website/index.html` — the required sentence in the hero; a shop-status line; nav links to Ember and For shops; a for-shops section; a labeled sample-invoice demo; one added Ember paragraph ("Ember is an AI, not a person."); canonical URL; a small WebSite JSON-LD block with no ratings; a longer meta description.
- `website/script.js` — sample demo render; chat greeting that says Ember is an AI and, when no service URL is set, that a message is not sent; launcher note "AI · not connected"; Escape closes the chat.
- `website/styles.css` — appended rules only. The earlier minified stylesheet is still there.
- `website/ember-chat.css` — style for the launcher note.
- `website/privacy.html` — a new "Ember chat" section. The older privacy paragraphs remain.

`website/ember-chat-config.js` is unchanged. The service URL is still empty.

## Checks

Local commands, matching `.github/workflows/pages.yml`:

- `node --check website/script.js` succeeded.
- The homepage HTML parser used by that workflow printed "Homepage HTML parsed successfully."

Browser, local `python3 -m http.server` on the `website/` directory, December 7, 2026, Chrome:

- Desktop about 1280px wide: the required sentence is above the existing headline. For shops opens the new section. Run sample invoice changes vanilla base from 6 to 8 tubs, whole milk from 3 to 7 gal, and paper cups from 12 to 20 sleeves, with the status "Suggested. A person must confirm before any record changes." Reset returns Unconfirmed. Talk with Ember says she is an AI and that the service is not connected. Submitting "hello" does not add a user bubble and shows the existing not-configured status. Escape closes the panel. The chat button sits above the Meet Ember card with a gap, not on top of it. The demo status column is readable. Network requests use `ember.svg`, not `ember-3d.jpg`.
- Mobile about 390px wide: the required sentence is visible. The page does not scroll sideways (`scrollWidth` matched the viewport). Discover our mission is not covered by the chat button. The Meet Ember card is in normal flow at the bottom of the page on small screens so it does not cover the hero. Run and Reset still work. The shop-status paragraph has a solid background so the hive graphic does not show through the letters.

A decorative orbit still extends a few pixels past the right edge. `overflow-x` on the page clips it, and a scroll attempt stayed at x = 0.

Not done: a screen-reader pass, a formal WCAG audit, field Core Web Vitals, or a check of the live Pages URL after merge. The live site does not include these edits until a human merges and the Pages workflow deploys from `main`.

## Preservation

The original hero headline, mission, principles, concept-demonstration tabs, Ember section, and privacy paragraphs are still in the files. New copy was added around them.
