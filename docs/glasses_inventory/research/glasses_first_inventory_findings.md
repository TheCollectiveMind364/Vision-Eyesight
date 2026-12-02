# Collective Vision inventory findings and pilot

December 1, 2026

**Product direction.** The shift lead uses the glasses for the walkthrough and the phone to interpret evidence, resolve exceptions, and finalize stock. **First experiment.** Use the iPhone to record one short video per shelf row and establish a reference before comparing the glasses. This follows the [Grok start plan](https://github.com/TheCollectiveMind364/Future-Endeavors/blob/13cdade91abfb31786e5634004d06a78050a357d/docs/START_NOW.md) and Robert’s [video correction](https://github.com/TheCollectiveMind364/Future-Endeavors/blob/13cdade91abfb31786e5634004d06a78050a357d/docs/VIDEO_NOT_PHOTO.md), which supersedes the still-photo instructions and the wording in the original test log.

## First ten shelf clips

- Record one close, slow iPhone sweep per row. Keep the row in view. Start with easy rows and include lookalike packaging, overlap, glare, and a cut-off row. Use approved locations and keep other people out of frame.
- Record the model’s first SKU, visible quantity and unit, plus any reason it could not answer. Review questionable results using the same clip before asking for a retake. Preserve both passes and the reviewer. Deduplicate across frames. A package appearing in six frames is one package.
- Independently record the visible reference by SKU and unit before revealing the estimate. Record any employee estimate separately. For the later freezer trial, also do a physical count that covers the back row.
- Keep footage in private working storage and move it to the designated archive. Git holds code and test metadata with an evidence reference. Keep video files and storage credentials out of Git.
- Report exact SKU-and-count matches per row, absolute count error in the same unit, wrong SKUs, abstentions, retakes, and time through review. Include abstentions in the overall denominator and report the answered subset separately. Ten clips expose failure modes. Grok’s 97–98% target and the suggested human baseline are unmeasured hypotheses.

Suggested test-log fields: date, site or zone, clip ID, SKU, unit, first estimate, flag and reason, second-pass result or retake, reviewer, staff estimate, independent visible reference, absolute error, review time.

## Glasses and phone behavior

1. Start with named freezers and shelf sections. On glasses, show or speak the active area, give a brief acknowledgement after a durable save, and offer capture, next, skip, repeat, and undo. Offer one rescan prompt while the door is open if a better angle can help. Queue ordinary exceptions for the phone. Interrupt immediately if capture has stopped or evidence cannot be saved.
2. Compare Ray-Ban Meta Gen 2 on the same shelf tasks once the phone baseline exists. Gen 2 is displayless. Test audio cues and camera capture there. Use Meta Ray-Ban Display for a separate visual-and-voice trial if available. Prototype against the existing native phone integration path and verify locked-phone capture, voice, local link recovery, and release requirements on the exact devices. A Safari prototype can validate phone video and review before that integration. [Meta Wearables Device Access Toolkit](https://developers.meta.com/wearables/device-access-toolkit/)
3. Open the phone directly to the current draft. Show areas captured and skipped, with exceptions in route order. Put the evidence, unit, reason, and numeric edit together. Offer a second view for possible duplicates, quick reassignment for unknown SKU, and a manual count for hidden stock. Keep scroll position after a correction.
4. Record what was visible separately from what was confirmed. Use wording such as **Estimated · 3 tubs visible**, **Back row hidden · total unknown**, and **Unknown product · 2 boxes visible**. Zero requires explicit confirmation. Convert cases to tubs only with a known sealed pack size. Open-tub contents need manual input or a separately validated measurement.
5. Let the manager explicitly confirm a listed group of straightforward estimates. Keep unresolved items out of that group. For a partial close, name what was skipped and leave those official quantities untouched. Preserve evidence, original proposal, reviewer, timestamps, and confirmed quantity. Record a dated amendment if a finalized count changes.
6. Preload the route and catalog. Distinguish **Saved on this phone**, **Analysis pending**, and **Synced**. Test internet loss separately from glasses-to-phone link loss, plus app restart and repeated submission. Preserve the draft and offer phone capture or manual entry when needed.

## Evidence behind the choices

| Source | Implication for the pilot |
|---|---|
| [Speeda Vision](https://www.speeda.ai/speeda-vision) | Its vendor demo shows phone-based shelf counts with a flagged unknown and human confirmation. Use the interaction as a comparison. Its public demo supplies no benchmark for freezer accuracy or repeated staff use. |
| [NomadGo and Starbucks deployment presentation](https://www.youtube.com/watch?v=_y6P-kXctlY) and [Reuters reporting on retirement](https://www.marketscreener.com/news/starbucks-scraps-ai-inventory-tool-across-north-america-ce7f5aded18ffe2d) | Starbucks retired the automated count in May 2026. Measure wrong product identities, missed uncertainty, and manager rework under ordinary shifts before relying on estimates for ordering. |
| [Scandit MatrixScan Count](https://www.scandit.com/products/matrixscan-count/) and [CountThings](https://www.countthings.com/en/faq) | Mark visible instances on saved evidence. Barcode scanning and template counting are useful comparison methods when labels or boundaries are visible. |
| [MarginEdge mobile counts](https://help.marginedge.com/hc/en-us/articles/6766940782355-Mobile-Inventory-on-your-Phone), [MarketMan reviews](https://www.capterra.com/p/136439/Marketman-Restaurant-Inventory/reviews/), [WISK offline behavior](https://help.wisk.ai/en/articles/4925254-does-the-mobile-app-work-offline), and [Sortly Stock Counts](https://help.sortly.com/stock-counts) | Keep physical shelf order, preserve the reviewer’s place, distinguish local from synced progress, and support recount or explicit adjustment. MarketMan reviewers reported losing their place on edit and sync lag in walk-ins. |
| [DHL vision-picking rollout](https://group.dhl.com/content/dam/deutschepostdhl/en/media-relations/press-releases/2019/pr-smart-glasses-20190521.pdf) and [LYDIA Voice at NORMAL](https://epg.com/wp-content/uploads/epg_lydia-voice_case-study_normal_enu.pdf) | Prompts work best when tied to a known location and a physical action. These are structured picking examples. Freezer inventory still needs to identify unexpected and hidden stock. |

## Ice cream shop decision

Compare the existing method, phone video with review, and glasses capture with the same review flow. Rotate route order where practical and repeat with more than one lead. Measure time through finalization, phone pulls, repeat visits, final count and SKU errors, incorrect guesses that went unflagged, and which method people choose after several ordinary shifts. Progress when glasses reduce total work while preserving count accuracy and reliable saves. Start with sealed tubs, cases, and ingredient boxes across a few named zones.

Once counting is repeatable, Grok’s plan adds one purchase statement or old count sheet and a follow-up about two weeks later. Compare expected stock, visible stock, and the physical count with known usage and waste. Keep POS integration, automated ordering, 3D mapping, and inferred open-tub contents outside the first pilot.
