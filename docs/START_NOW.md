# Start now

**Date:** November 30, 2026
**From:** Robert, by voice. Written up by Grok.
**Status:** This is the current plan. Older docs that say "wait for a POS name" or "do not build yet" are out of date.

## What we are building

A food-business tool that looks at a shelf and says about how many of each visible item are there. The phone comes first. The Ray-Ban Meta Gen 2 uses the same screen later. Paperwork (purchase statements, old inventory sheets) gets uploaded so a later visit can check "what should be left" against "what we see." The reason to care is food waste: a count a shop can trust, repeated, so they throw less away.

We are not locked to one restaurant. Any shelf we can stand in front of is a valid test. Smith's bread, a Jimmy John's chip rack, and our own kitchen all count.

## Decisions already made

- Build now. Stop adding research papers.
- Robert has an iPhone. The first version is something that opens on that phone. An iOS simulator cannot see a real shelf, so it is not the test.
- Do not block on Square, Shopify, or whatever register the shop uses. Uploads come after the camera count works.
- The glasses are the same camera job, later. Developer Mode and the Meta SDK wait until the phone count has been compared to a real count.
- A person only fixes a number that is obviously wrong. They do not type the shelf in by hand first.
- Accuracy he wants: about 97–98%, because a person counting is around 90%, and the savings have to be real. We have not measured this. The shelf test is how we measure it.
- What the model sees is the front. It does not see the row behind.

## What Robert does next

This is the whole human start. No app required.

1. Tonight or tomorrow, pick one easy shelf. A chip rack (rows of bags) is better than a bread wall. One bread row is fine.
2. On the iPhone, take one photo per row. Stand close. Fill the frame with that row.
3. Send the photos into the Grok, Claude, or ChatGPT chat.
4. Ask the person who stocks it how many they think are there. If you are allowed, count the front row yourself.
5. Write three numbers in `docs/shelf_tests/TEST_LOG.md`: model, employee guess, actual count.

That is the first proof. Ten rows like that tell us if we are near 90% or near 98%.

## What the other AIs build

The Android folder `apps/collective-vision-android` is not an installable app. It has one Kotlin file and no Gradle project. Robert's phone is an iPhone, so do not make Android the first build.

Build a phone web page he can open in Safari:

1. One button. It opens the camera.
2. He takes a photo of one row.
3. The photo goes to a vision model.
4. The screen shows the item name and about how many are visible. Say "visible," not "in stock."
5. He can type the real count next to it. Save place, time, model count, and real count.

After ten logged rows, and only then:

- Swap the camera source to the Gen 2 through Meta's Device Access Toolkit.
- Add one document upload (a purchase statement or old inventory sheet).
- A second visit about two weeks later compares what should be left with what the camera sees. Waste and what got thrown out are fields on that second visit, not a separate product.

## How counting works, so nobody picks the wrong tool

- First version: a vision model answers from the photo. Ship this. It will sometimes be off by one on a clean row.
- If those misses are too big, add a detector (YOLO-style) that draws one box per visible item and counts the boxes. Keep the vision model for the name on the package.
- Off-the-shelf image matching is weak on real shelves (one 2026 shelf test had untuned CLIP near 41% top-1 SKU accuracy versus about 89% when the model was trained on shelf photos). Do not start by training a SKU model.
- Retail detectors on public shelf sets often land well below a perfect count once items are blocked. Treat published accuracy numbers as lab results, not as our result.

## Assignment

Claude and ChatGPT: read this file and build the Safari page. Do not open with the glasses SDK. Do not write another strategy document. Put the page in the repo as a pull request.

Robert: take the first row of photos.
