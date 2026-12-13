# Collective Vision | Inventory handoff for a new chat

## Start here

> Continue as my product and engineering partner. We’re building a camera inventory assistant for independent shops, starting with iPhone and eventually glasses. Shop separation comes first. Help me prove we can finish an accurate count faster than the owner’s current method, including corrections. Give me one short phone instruction at a time. Start with the two-shop test below. When researching, use primary sources, link them, and distinguish measured results from hypotheses. Solve for unfamiliar products across categories. Avoid rules tailored to one brand. If you cannot see my phone or repo, say so and work from this brief.

[Repository and working branch](https://github.com/TheCollectiveMind364/Vision-Eyesight/tree/ai/chatgpt/live-count) · [Camera dependency PR #93](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/93) · Base revision a2ff9730. Check the live branch and review status before editing. This is a prototype.

## What the owner should experience

An employee encounters a new flavor, scans its barcode, then shows the front. The app proposes a readable identity and a description of the distinguishing package features. Ideally the employee only verifies and locks it. A later scan should recognize two identical bottles as two physical objects. A holiday label can be approved as another appearance of that product. A new flavor or size needs its own identity. AI must never silently rewrite a locked definition or move a barcode. Owners control corrections.

A single and a six-pack have distinct sellable records, barcodes and prices. Keep both the sale format and the equivalent unit count. Eight loose bottles plus one sealed six-pack means 14 bottles in total. A shop can sell that pack at its own price. Never add its six visible bottles again. A partially opened pack needs an explicit remaining count.

## What exists today

- The live camera feeds detection and tracking. Portrait preview, reconnect and removal of demo inventory from live matching addressed early phone problems. The earlier trial showed two unknown objects and unrelated demo matches. Seeing two boxes proves neither identity nor a saved count.
- A barcode starts registration. An earlier trial proposed address and warning text as a name. The revision asks for front-label evidence and uses Apple Foundation Models when available on supported iOS 27 devices, with text retry and selectable label words or manual editing as fallback. There is no verified universal barcode lookup. The full automatic appearance writer remains a goal.
- Local product records support a stable ID, barcode links, appearance fingerprints, text records (product.txt), optional prices, locking and alternate appearances. Registration does not retain the original photo. A text description alone may lose details that distinguish two flavors.
- Linked pack counting still needs human confirmation. The entered breakdown replaces the session’s automatic quantity for that product. Include all its loose units, sealed packs and remaining units across the session. Automatic reasoning about which bottles are inside a pack is still unproven.
- Practice, local shops and authenticated business scopes use separate storage. Local shop entry uses a PIN distinct from manager approval. Shop names remain visible. Practice holds legacy test data and has no shop PIN. No local PIN recovery flow. Leaving a shop or backgrounding can end an unsaved session. Treat this as device-local separation. Server authorization, cross-device sync and independent security review remain open.
- Xcode built and launched the update on an iPhone. 38 selected Mac tests passed, including shop isolation, label logic, tracking and product records. iOS sources and tests were type-checked during development. The full iOS suite, live AI accuracy, shop switching on hardware, Android and glasses remain unverified in this update.

## First phone session — use invented data only

1. Continue in offline mode, choose Create shop and make Shop A with a test PIN of at least six digits. Keep PINs out of chats. Use Count → Start Live Count. Scan one barcode, open Verify product, turn one front label toward the camera for about two seconds. Record the exact proposed name before correcting anything. Check flavor, size and unit. Confirm and lock only if right.
2. Save a test price and count. Leave, create Shop B with a different PIN and scan the same barcode. Check for A’s name, price, learned appearance, count, pending approvals and schedules. A fresh reading of printed words may match. A private value from A must never appear. Save different values in B. Reopen A and verify its original values. Repeat after backgrounding, force quit and a wrong PIN. Stop on any leak.
3. In A, show two identical loose bottles, pan away and return. Check for two, then repeat with the barcode hidden. Record suggested identity, observed boxes, accepted quantity and saved quantity separately.
4. Register the outer barcode separately and link six singles. Try one sealed pack plus eight loose units, then open the pack and move two bottles out. The second count is ten loose plus four remaining, still 14. Verify prices and reopen after saving.

## Research program — what could make this worth switching to?

These are proposed investigations. Use the first three to decide what to build next. For each investigation, report the smallest useful experiment, primary evidence, failure cases, cost per shop, and a decision to proceed, change course or stop.

### 1. Can we earn a shop’s trust on a shared phone?

Draw the path of a scan through frames, recognition, drafts, storage, approvals, exports, backups and future sync. Identify who can read each stage and when data expires. Test two shops with the same barcode and conflicting private values. Switch while a label request is in flight. Simulate a damaged catalog, revoked access and offline work that reconnects after the user changes shops. Check search, previews, logs and exported files as well as the main screen.

Research owner, manager and counter permissions, lost-device recovery, local file protection and server-enforced shop membership. Decide which data can ever be shared. Default to private prices, sales, counts, corrections and learned appearances. Any cross-shop disclosure blocks a pilot. Document what happens to unsaved work on lockout before asking employees to rely on it.

### 2. Where does inventory actually cost the owner time?

With permission, shadow one count from preparation through reconciliation. Ask the owner to show the last discrepancy, how they count open cases, where stock hides and which system receives the final number. Time setup, walking, identification, arithmetic, recounts and data entry separately. Ask what mistake would make them abandon the app.

Choose one shelf with roughly 20–30 distinct products. Have two people count independently and resolve differences before scoring. Freeze stock movements or record every sale and restock. Alternate which method goes first on comparable shelves. Repeat on another day with a different worker. Measure the first setup and the repeat visit separately. If reconciliation consumes the most time, prioritize review and export before spending another month on the detector.

### 3. What evidence identifies the exact product?

Compare barcode plus a shop catalog, front-label text alone, visual similarity alone and a combination. Test familiar products, unseen flavors, nearly identical sizes, store brands, reflective wrappers and seasonal art. Include items absent from the catalog. Keep different days and physical examples for evaluation so adjacent video frames cannot inflate results.

Score exact brand, line, flavor, size and pack format together. Report wrong confident matches, correct suggestions, unknowns, time to lock and typing required. Compare a request to rotate the item against showing two choices. Prefer another view when the evidence is ambiguous. Investigate GS1 identifier rules, barcode data providers, rights to cache results, coverage on actual shop codes and offline fallbacks. Test printed warnings, distributor addresses and nutrition panels as deliberate traps.

### 4. What should a product remember after the picture is discarded?

Compare description only, compact visual fingerprint only and both together. Draft fields for container shape, label layout, dominant colors, logo position, readable distinguishing words, size and packaging. Mark uncertain fields unknown. Attach evidence source and model version. Keep identity, approved appearances and observations separate. Try a holiday variant beside a different flavor with the same colors.

Measure storage per product, retrieval time at 100, 1,000 and 10,000 records, and accuracy after a model upgrade. If old fingerprints become incompatible, can the shop refresh them during ordinary counts? Test whether deleting the image prevents correction. Any temporary image study needs permission, a deletion deadline and a way to verify deletion. Keep default operation photo-free.

### 5. Can a camera tell how many physical objects it has already seen?

Build a repeatable shelf with identical packages. Film or perform a slow pass, reverse sweep, pause, hand obstruction, fast pan and return to the same shelf. Compare tracking alone with guided shelf sections and spatial anchors. Track missed objects and duplicates separately because their errors can cancel. Try a simple “section complete” control before introducing more complex mapping.

Test transparent wrap, a loose bottle in front of a case, stacked cartons and empty display boxes. Compare pack outline detection with a quick confirmation of sealed, opened and loose quantities. For hidden rows, test a side-view prompt or staff-entered depth. Measure how often a prompt fixes an error and how much time it costs. Never infer hidden quantities solely from visible fronts.

### 6. How do we import a shop without disrupting its existing system?

Ask a willing owner for a redacted sample export or create a synthetic equivalent. Research the actual point-of-sale system’s export format and API terms. Preserve leading zeros, internal item IDs, location, unit of measure, pack relationships, currency and effective price. Separate catalog definitions from stock snapshots. A product appearing in a file does not prove it is on the shelf.

Prototype a read-only CSV preview inside one selected shop. Show new, matched, conflicting, duplicate and rejected rows. Try a second import, changed price, ambiguous barcode and wrong-shop file. Require explicit owner review for conflicts and locked records. Test undo and reconciliation against the source totals. Keep writes to the point-of-sale system disabled during pilots. Later investigate simultaneous counters, offline retries and duplicate submissions.

### 7. Will people keep using it for a full shift?

Compare silent highlights, haptics and spoken prompts in a noisy store. Watch one-handed use, gloves, low light and interruptions. Run a 30-minute count on an older supported phone and a newer one. Measure battery change, heat, dropped frames, delay until feedback and recovery from calls. Try airplane mode and unavailable AI. Find the slowest step a worker notices. Explore glasses only after the phone workflow demonstrates a measurable benefit and hands-free use solves an observed problem.

### 8. What evidence justifies expanding?

Calculate monthly value from minutes saved per completed count × counts per month × hourly labor cost ÷ 60. Deduct onboarding, review, hardware, support and data fees. Ask owners what they would pay after using it twice. Compare a convenience shelf with a different category before generalizing. For a chain, investigate location permissions, audit trails, catalog versioning, single sign-on, retention, rollout support and recovery drills. Keep small-shop onboarding simple.

## Pilot scorecard and decision

Record one row per product per run using anonymous shop and shelf codes. Capture method, worker code, new or known product, true units, predicted units, final units, wrong identity, duplicates, misses, prompts, edits, elapsed seconds and failure reason. Keep private records out of the public repo.

- Report exact product counts as a fraction and sum absolute unit errors across products. Show results before and after review. A surplus of two and a shortage of two mean four errors.
- Include every correction and export in elapsed time. Report setup time separately and show raw sample sizes. Avoid broad claims from a single shelf.
- Proposed first target for discussion with the owner — at least 25% faster on repeat counts with final error no worse than manual, zero shop leaks and zero silent locked changes. Any violation of isolation or locked identity stops testing with real data. Repeat on another shelf before expanding.
- Bring the next chat the worst three failures and one successful run. Ask which single experiment best distinguishes a camera problem, a matching problem and a workflow problem.

## Engineering restart

Read AGENTS.md and the iOS README. Work under apps/collective-vision-ios. Search for ShopWorkspace, ShopIsolationTests, ProductRegistrationTests and VisualReferenceTests. Fetch the detector with python3 scripts/fetch_efficientdet_lite0.py ios from the repository root. Keep local signing, model binaries and private shop data out of Git. Review the dependency before retargeting the draft. Preserve shop files on rollback and test compatibility on copies before opening newer data in an older build.
