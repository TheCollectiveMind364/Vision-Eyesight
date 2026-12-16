# 32 companies and delayed responses · December 15, 2026 MST

Codex · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · ai/codex/academy-natural-language · [previous experiment](../parallel/REVIEW.md) · [UTC extracts and source hashes](results.txt) SHA-256 285f862d0d50001073613dcb7274bfec053f6da25c3e51abc90c0325814e11ff

[GitHub run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49722648685/job/153169680909) at 071469a32596ac6f143a5006e00f8e733942aec7 passed. Reproduce with the Inventory bot isolation lab workflow or [Linux instructions](../../../../Lab/README.md). The [test](../../../../Lab/parallel.py) assigns 32 synthetic companies numbered 3 through 34 one backend each, barcode 007 and 100 plus the company number in units. All 32 tried a neighbor's ticket and were denied. Each then ran its own lookup. The observer saw all 32 distinct backends waiting at the same transaction barrier before releasing any of them. 32/32 product IDs and quantities matched. No outstanding tickets remained. Earlier commit, rollback, revocation and PostgREST checks passed.

[Swift reader test](../../../../Tests/HostInventoryTests.swift) · from apps/InventoryBots with Swift 6.4.2 run
Test Suite 'All tests' started at 2026-12-15 22:01:05.323.
Test Suite 'All tests' passed at 2026-12-15 22:01:05.324.
	 Executed 0 tests, with 0 failures (0 unexpected) in 0.000 (0.001) seconds
◇ Test run started.
↳ Testing Library Version: 2403
↳ Target Platform: arm64e-apple-macos14.0
◇ Suite CatalogLabelMatcherTests started.
◇ Suite VisualReferenceTests started.
◇ Suite "Physical instance tracking" started.
◇ Suite ShopIsolationTests started.
◇ Suite LiveShelfCounterTests started.
◇ Suite LabelIdentityTests started.
◇ Suite "Live count session" started.
◇ Test partialWordsAndCodesDoNotMatch() started.
◇ Test exactAndAmbiguousLabels() started.
◇ Test repeatedFramesCountOnePhysicalObjectOnce() started.
◇ Suite DefinitionTests started.
◇ Test rejectsUnrelatedAndAmbiguousMatches() started.
◇ Test badShopFileNeverFallsBackToPractice() started.
◇ Test differentProductsAreTrackedSeparately() started.
◇ Test invalidGeometryAndConfidenceAreRejected() started.
◇ Suite ProductRegistrationTests started.
◇ Test nonFoodProductsUseSameEvidenceRule() started.
◇ Test backPanelCannotSupplyAName() started.
◇ Test sameBarcodeIndependentCatalogsAndReferences() started.
◇ Test mixedLabelsRequireVisibleNameAndVariant() started.
◇ Test uncertainEvidenceNeverCounts() started.
◇ Test reappearanceAfterTrackLossRequiresManualReview() started.
◇ Test oneFrameCannotConfirmAndTwoPackagesCountOnceEach() started.
◇ Test twoSameSkuObjectsReceiveSeparateCounts() started.
◇ Test lowConfidenceObjectDoesNotConfirmCount() started.
◇ Test independentProductsAndSessionReset() started.
◇ Test sessionPromotesLabelAndFlagsLostTrack() started.
◇ Test worseLookDoesNotOverwriteABetterEstimate() started.
◇ Suite PackageCountTests started.
◇ Test pausedSessionTakesNoNewObservations() started.
◇ Test finishThenStartOverClearsTheEstimate() started.
◇ Test rangesAddUpAsRanges() started.
◇ Test recognizedLabelDoesNotInventAUnitCount() started.
◇ Test secondLookWithBetterConfidenceRefinesTheCount() started.
◇ Test cameraStoppingPausesTheCount() started.
◇ Test refusesToStartWithCameraOff() started.
◇ Test mockDetectorDoesNotScriptNewLiveStoreLocations() started.
◇ Test continuousDetectorKeepsScanningAfterAnEmptyFrame() started.
◇ Test hiddenStockIsUnknownNotGuessed() started.
◇ Test buildsTheListLiveFromTheWalkthrough() started.
◇ Test twoLooksOfOneProductAreNotCompetingProducts() started.
◇ Test lockedIdentityAndSeasonalCodesSurviveReload() started.
◇ Test priceAndLabelDrafts() started.
◇ Test invalidNameAndOptionalFingerprint() started.
◇ Test rememberedWithReferenceAndNoStockChange() started.
✔ Test differentProductsAreTrackedSeparately() passed after 0.001 seconds.
✔ Test invalidGeometryAndConfidenceAreRejected() passed after 0.001 seconds.
✔ Test rejectsUnrelatedAndAmbiguousMatches() passed after 0.001 seconds.
✔ Test partialWordsAndCodesDoNotMatch() passed after 0.001 seconds.
✔ Test reappearanceAfterTrackLossRequiresManualReview() passed after 0.001 seconds.
◇ Test sealedOpenedLooseAndOtherProducts() started.
◇ Test repeatedAndNestedScansDoNotStack() started.
◇ Test persistentLinkRejectsConflictsAndKeepsStock() started.
✔ Test repeatedFramesCountOnePhysicalObjectOnce() passed after 0.001 seconds.
✔ Test lowConfidenceObjectDoesNotConfirmCount() passed after 0.001 seconds.
✔ Test twoSameSkuObjectsReceiveSeparateCounts() passed after 0.001 seconds.
✔ Test independentProductsAndSessionReset() passed after 0.001 seconds.
✔ Suite VisualReferenceTests passed after 0.001 seconds.
✔ Suite "Physical instance tracking" passed after 0.001 seconds.
✔ Test oneFrameCannotConfirmAndTwoPackagesCountOnceEach() passed after 0.001 seconds.
✔ Test nonFoodProductsUseSameEvidenceRule() passed after 0.001 seconds.
✔ Test backPanelCannotSupplyAName() passed after 0.001 seconds.
✔ Test uncertainEvidenceNeverCounts() passed after 0.001 seconds.
✔ Test sessionPromotesLabelAndFlagsLostTrack() passed after 0.001 seconds.
✔ Suite LiveShelfCounterTests passed after 0.001 seconds.
✔ Test exactAndAmbiguousLabels() passed after 0.001 seconds.
✔ Test mixedLabelsRequireVisibleNameAndVariant() passed after 0.001 seconds.
✔ Suite CatalogLabelMatcherTests passed after 0.001 seconds.
✔ Suite LabelIdentityTests passed after 0.001 seconds.
✔ Test badShopFileNeverFallsBackToPractice() passed after 0.044 seconds.
✔ Test sameBarcodeIndependentCatalogsAndReferences() passed after 0.044 seconds.
✔ Suite ShopIsolationTests passed after 0.044 seconds.
✔ Test worseLookDoesNotOverwriteABetterEstimate() passed after 0.054 seconds.
✔ Test recognizedLabelDoesNotInventAUnitCount() passed after 0.062 seconds.
✔ Test secondLookWithBetterConfidenceRefinesTheCount() passed after 0.062 seconds.
✔ Test finishThenStartOverClearsTheEstimate() passed after 0.062 seconds.
✔ Test rangesAddUpAsRanges() passed after 0.062 seconds.
✔ Test mockDetectorDoesNotScriptNewLiveStoreLocations() passed after 0.062 seconds.
✔ Test buildsTheListLiveFromTheWalkthrough() passed after 0.061 seconds.
✔ Test invalidNameAndOptionalFingerprint() passed after 0.061 seconds.
✔ Test lockedIdentityAndSeasonalCodesSurviveReload() passed after 0.061 seconds.
✔ Test persistentLinkRejectsConflictsAndKeepsStock() passed after 0.061 seconds.
✔ Test refusesToStartWithCameraOff() passed after 0.062 seconds.
✔ Test cameraStoppingPausesTheCount() passed after 0.062 seconds.
✔ Test sealedOpenedLooseAndOtherProducts() passed after 0.061 seconds.
✔ Test priceAndLabelDrafts() passed after 0.061 seconds.
✔ Test hiddenStockIsUnknownNotGuessed() passed after 0.061 seconds.
✔ Test rememberedWithReferenceAndNoStockChange() passed after 0.061 seconds.
✔ Test repeatedAndNestedScansDoNotStack() passed after 0.061 seconds.
✔ Test twoLooksOfOneProductAreNotCompetingProducts() passed after 0.061 seconds.
✔ Suite PackageCountTests passed after 0.062 seconds.
✔ Suite ProductRegistrationTests passed after 0.062 seconds.
✔ Suite DefinitionTests passed after 0.062 seconds.
✔ Test continuousDetectorKeepsScanningAfterAnEmptyFrame() passed after 0.089 seconds.
✔ Test pausedSessionTakesNoNewObservations() passed after 0.213 seconds.
✔ Suite "Live count session" passed after 0.214 seconds.
✔ Test run with 38 tests in 10 suites passed after 0.214 seconds.
The Mac denied nested SwiftPM sandbox creation. Retried this dependency-free package with the outer sandbox intact, corrected a Swift Testing diagnostic string compilation error, then 61/61 tests across 14 suites passed. Cache and CoreData notification diagnostics occurred. The intercepted response returned 14 units under unchanged identity. Five held replies were denied after changing company, store, user, logging out or returning to the original store with a rotated session generation. A host must rotate generation even if a user returns to the same store.

Synthetic only. No live database, model inference or hosted login. This measures overlapping transactions and a mocked reader, without measuring sustained throughput, UI rendering or cached transcripts. No deployment. Database teardown discards fixtures. Only tests and records changed. [Independent review pending](HANDOFF.md).
