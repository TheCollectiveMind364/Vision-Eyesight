# Live Counter on both phones · December 16, 2026 MST

**Later on December 16, 2026 · [Newer paired preview with practice memory](../practice-profiles/README.md)** · This earlier test used session-only names. Only profiles explicitly saved in the newer preview survive closing the camera.

Codex · ai/codex/academy-natural-language · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [tested source](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a12cb4415a2483ddc5ac73fa78edea73bcb81fa1) · [device review pending](HANDOFF.md)

## Verified preview · a12cb441

[Android download page](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944527539) · [Paired result](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944528089) · [App revision](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a12cb4415a2483ddc5ac73fa78edea73bcb81fa1)

The **collective-vision-debug-apk** ZIP is scheduled to expire on December 23 at 5:52 pm MST. The extracted APK is 212,429,144 bytes. Its SHA-256 is `c56d8aa8de999c3e8794208d1b48c63eaefb8ad10e24c9c83bb2a14d43408b98`. I downloaded and verified the archive, APK signature and preview identity. All 93 paired events, 77 Swift tests, six local JVM checks and five Android emulator tests passed. The barcode arrived within the live frame window. The full label passed a separate static test. Physical Android performance and independent review remain open.

## Install and open Android practice

Keep any existing Collective Vision installation and its local records. Use **Vision Counter Preview** for this test. This is a separate debug app with its own storage and callback scheme. It does not copy inventory from the original app.

1. Sign into GitHub in the phone browser with the account that has repo access. Open [the build page](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944527539) and check its result. Use a successful build with the preview identity verified below.
2. Under **Artifacts**, select **collective-vision-debug-apk**. Extract the ZIP and open **app-debug.apk**. Check for **Vision Counter Preview**. If the phone proposes replacing the original app, cancel. Never uninstall or clear an inventory app to resolve a signing error.
3. Open **Inventory → Ask camera • Live practice**. The rear camera needs permission. No glasses or store account are required for this practice. On iPhone, open **InventoryBots → Ask camera**.
4. Hold up the [synthetic practice card](../ask-camera/practice-label.svg). Try asking for the label, barcode or size. For a comparison, show the bars first, choose **Check front label**, cover the bars and confirm a name only if correct. Check the code again, then close. Nothing should carry to the next session.

**If the download says the artifact cannot be found**, check sign-in, run number and expiry. Follow [GitHub’s download steps](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts) from the run itself. Avoid saved temporary redirects. An old run, an expired ZIP and a failed job are different failure cases. [Android build history](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/workflows/collective-vision-android.yml?query=branch%3Aai%2Fcodex%2Facademy-natural-language) can help find the next successful preview. A green check alone does not verify the package identity. The exact failed link was not supplied. No access change was needed.

## What the two apps do

| Check | iPhone | Android |
| --- | --- | --- |
| Entry | [InventoryBots](../../../../App/AskCamera.swift) | [Inventory activity](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/InventoryActivity.kt) |
| Camera | [AVFoundation](../../../../App/PhoneProductCamera.swift) | [CameraX](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/AskCameraActivity.kt) |
| On-device readers | [Apple Vision](../../../../App/CameraReader.swift) | [Bundled ML Kit](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/CounterReader.kt) |
| Live answers | [Swift](../../../../App/Core/ProductObservation.swift) | [Kotlin](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/LiveCounter.kt) |

Both accept a fresh preview at most every 100 ms and start a product read at most every 850 ms. Only one read may be outstanding in one session. They use a 12 × 12 brightness grid to invalidate large changes, a 2.5-second freshness limit, a 30-second confirmation window and at most 24 explicit code/name pairings per session. These limits do not measure camera FPS, model latency or heat. Similar views can still confuse the motion check. The phones use different detectors and can report different objects.

The standalone Counter activity handles foreground practice. It contains no Qwen weights and performs no network lookup or inventory operation. The larger Android host still has separate networking, wearable and inventory features. Model libraries may send operational metrics. A read-only answer cannot authorize a count. No automatic SKU selection, identity carry-over between companies, stored photographs or counting a carrier and its contents.

On December 16 Robbie chose to remove automatic face checks from **live Ask camera** on both phones. Camera permission is still required. This feed does not screen or obscure people. Aim at practice products away from people and private labels. The [Android session limits](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/CounterSessionPolicy.kt) protect freshness. The separate Android photo and glasses features retain their previous handling. Neither platform saves practice photos or posts a stock change. CameraX delivers the latest analysis frame. The Counter activity disables screen capture on Android.

Both request 1280 × 720 where available. Android bounds the analysis copy to 640 pixels on its longer side while keeping the whole view. Small or distant codes could be harder to read. Both implementations answer barcode questions without waiting for label recognition. A verified code or conflict also takes priority on “What do you see?”. For label and size questions wait for a fresh read. A late reply does not carry over. The previous release could not read all three facts within the emulator deadline. The tests now measure live barcode eligibility and static full-label correctness separately. Test live practice on hardware before assuming equivalent performance.

The [paired delivery check](../../../../Evaluation/CameraParity/README.md) is now part of the development process. The matched practice features do not imply the full InventoryBots app or its local language model is installed on Android.

## Evidence and open checks

- [Reproduction commands and failure history](CHECKS.md) · [safe output](checks.txt) · [SHA-256](sha256.txt) · [earlier iPhone check](../ask-camera/DEVICE-CHECK.md).
- [Source of truth](../../../../../../START_HERE.md) · [review policy](../../../REVIEW.md) · [queue and superseded requests](../../../../../../docs/REVIEW_QUEUE_2026-12-15.md) · [identification rules](../../../../../../docs/contracts/product-identification-result-v1.md).
- No Android customer data, private device logs, photographed products, account details or signing keys were used for tests. APKs are outside Git. This is supervised practice. Independent review, camera speed on physical Android hardware and production readiness remain open.
