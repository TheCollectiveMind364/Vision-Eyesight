# Remembering a practice product on both phones

**December 16, 2026 · [Stable, editable name choices on both phones](../label-review/README.md)** · [258 paired events and native reader checks](../label-review/CHECKS.md) · [Device review pending](../label-review/HANDOFF.md).

December 16, 2026 MST · Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Tested app code](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/e6263f6c36ec5a9228d0592e643128aeea5fa36a) · [Results](CHECKS.md) · [Review pending](HANDOFF.md)

## Try a fictional package

1. On iPhone use **InventoryBots → Ask camera**. On Android use the separate **Vision Counter Preview → Inventory → Ask camera** in offline practice. [Download Android](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49950052810) while signed into GitHub. Under **Artifacts** extract **collective-vision-debug-apk** and open **app-debug.apk**. Keep the original app and its data.
2. Choose **What do you see?** and show just the barcode on the [practice card](../ask-camera/practice-label.svg). Tap **Check front label**. Cover the barcode, show the front and hold it steady. A different code, a delayed result or an expired comparison can cancel the operation.
3. Choose a suggested name. Check the displayed name, barcode, optional package type and measurement. Pick **Remember on this phone** only if all the details belong together. **Use name for this session** still clears on close. No typing is required. Cancel if anything is wrong.
4. Close the camera and reopen. A single saved barcode should identify the reviewed profile. A matching front name and size alone can give **Possible match**. Verify the barcode. A similar front, competing products, or a missing or conflicting measurement cannot confirm identity.
5. To correct a profile, show its barcode again, tap **Forget this product**, confirm **Forget on this phone** and repeat the review. The app cannot overwrite a saved barcode from a later camera reading.

The app proposes lettering from the front. If exactly two usable front lines appear, it can offer both together, such as a brand and flavor. It does not guess which word is the brand. A single printed measurement on its own line or preceded by an accepted net-weight or net-volume label can be included. The packaging hint comes from the local image classifier. This is text evidence, not a learned visual fingerprint. A hidden label, angle change or seasonal design can still prevent a match. No unverified product name is fetched from the internet.

## Storage and consent

This first version is for **synthetic practice on a personal test device**. Anyone using standalone practice on that installation can see saved labels by scanning matching products. Use fictional examples only. The library has no account login and cannot provide tenant authorization. The iPhone app's standalone practice camera is separate from company desks. Android does not open this library when a business is selected. Production customer profiles remain blocked pending authenticated, tenant-bound storage and review.

Only the four reviewed fields persist in a small app-private file. No raw image, complete OCR transcript, scene grid, account identifier, customer history or quantity is in that file. iOS uses an Application Support subfolder excluded from backup with complete file protection. Android uses the app's no-backup directory. There is no sync. A saved label will not appear automatically on another phone. Deleting the app can remove this practice data. Personal or private information should stay out of view. The live practice preview does not blur faces.

For this prototype Codex chose a 128-profile limit and a 32 KiB read limit to bound storage and validation. A full library still supports session-only practice. Damaged or out-of-date storage blocks updates. No eviction or silent replacement. A name always needs an explicit human choice. Scanning, saving and forgetting have no stock operations. [Identification boundary](../../../../../../docs/contracts/product-identification-result-v1.md) · [Paired phone policy](../../../../../../AGENTS.md).

## Code map

| Behavior | iPhone | Android |
| --- | --- | --- |
| Local evidence and storage | [PracticeProfiles.swift](../../../../App/Core/PracticeProfiles.swift) | [PracticeProfiles.kt](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/PracticeProfiles.kt) |
| Live decisions | [ProductObservation.swift](../../../../App/Core/ProductObservation.swift) | [LiveCounter.kt](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/LiveCounter.kt) |
| Review and removal | [AskCamera.swift](../../../../App/AskCamera.swift) | [AskCameraActivity.kt](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/AskCameraActivity.kt) |
| Safety tests | [PracticeProfileTests.swift](../../../../Tests/PracticeProfileTests.swift) | [PracticeProfileTest.kt](../../../../../collective-vision-android/app/src/test/java/com/collective/vision/counter/PracticeProfileTest.kt) |
