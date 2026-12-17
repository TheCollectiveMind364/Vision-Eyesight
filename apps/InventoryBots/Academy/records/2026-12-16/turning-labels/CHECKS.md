# Paired app and barcode feasibility checks

December 16, 2026 MST · Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [App diff](https://github.com/TheCollectiveMind364/Vision-Eyesight/compare/3b45ff4c4eecef9fc67426b72b029e4f9e8c16b2...a451a9dc58679869065a5ad13d8f6f7fa6a8904d) · [Rules](../../../../../../AGENTS.md) · [Independent checks pending](HANDOFF.md)

## Device result and decision

The signed iPhone build installed and ran through Xcode. The command-line device listing timed out, Device Hub initially showed an unavailable phone and the USB connection later returned. Xcode reported running, then detached. The signed binary passed verification and included the new prompt. Restored the original project after local signing. The field check still produced an unusable uppercase name. [Limitations and next investigation](README.md). No physical Android or glasses test, representative accuracy or speed claim. No new phone update was made for the [subsequent barcode study](barcode-study/README.md).

## Synthetic results

- [Before](before.txt) · [21 added observations](before.tsv). Both old implementations reproduced the same failures with a simulated package. Maker credit filled all three choices even with a flavor visible below. A 750 mL reading followed by a similar 250 mL reading allowed one stale profile to be saved. The baseline script restores only the input-format extension to the old test runners in a temporary copy. Its 279 matching outputs mean the bugs reproduced.
- [After](answers.txt) · [Cases](../../../../Evaluation/CameraParity/cases.tsv). Both engines gave byte-identical results on all 413 events. The original 258 responses were unchanged. The 155 additional events test producer lines, full and incomplete fronts, unrelated names, retries, timing, changed size, a changed name that returns, cancellation, label questions and stock refusal. The first suggestion at 271030 ms contains the product type. The conflicting sizes at 302040 ms cancel without storing. Printed details remain readable in the separate label answer.
- [Apple reader](LabelReadCheck.swift) on Mac returned the expected first name for three complete flat labels, kept three incomplete ones partial, recovered 6/6 printed sizes and offered zero producer lines. The fixtures use clean fonts and a larger producer line. No test of stylized lettering, glare or curvature. Results did **not** predict success on the real package.
- 82 Swift tests, 11 local JVM tests, 6 pairing guard tests passed. Session scenarios overlap. The initial local JVM invocation used the wrong directory. Running from the Android root fixed relative paths. The local JVM tests use the real counter logic with an Android clock stand-in. [Paired run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49961510530), [isolation lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49961510577) and [database test workflow](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49961510659) passed.
- Generic iOS, iOS Simulator and macOS builds passed. The iPhone development archive passed signature checks before and after extraction. The [Android preview build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49961510411) passed, including native unit tests and 5 emulator tests on Android 16. These did not operate the new picker. ZIP digest matched Actions. Extracted package com.collective.vision.preview had the camera activity and expected preview callback. APK v2 signature passed with the same preview signer as before. Artifact 17073873076 expires December 23 at 7:50 pm MST. [Checks and digests](checks.txt) · [Evidence integrity](sha256.txt).

## Reproduce

Use the checkout containing this record with app sources at a451a9dc. Tested on macOS 27.2.1, Xcode 27.2, Swift 6.4.2 and Kotlin 2.2.21 targeting Java 17. Local Kotlin ran through the embeddable JVM compiler and JDK 25. Use JDK 17 and the SDK and generated resources from the [Android workflow](../../../../../../.github/workflows/collective-vision-android.yml) for native tests. See [build commands](../android-counter/CHECKS.md). No live database, customer records or raw camera captures.

```sh
record=apps/InventoryBots/Academy/records/2026-12-16/turning-labels
suite=apps/InventoryBots/Evaluation/CameraParity
(cd "$record" && shasum -a 256 -c sha256.txt)
bash "$record/baseline.sh"
python3 -B "$suite/test_pair.py"
python3 -B "$suite/pair.py" "$(git rev-parse 3b45ff4c)" "$(git rev-parse a451a9dc)"
bash "$suite/check.sh"
(cd apps/InventoryBots && swift test --disable-sandbox -j 1)
(cd apps/collective-vision-android && ./gradlew testDebugUnitTest assembleDebug -PcounterPreview=true)
(cd apps/collective-vision-android && ./gradlew connectedDebugAndroidTest -PcounterPreview=true)
bash "$record/reader-check.sh"
```

Open the temporary Package.swift in Xcode, select LabelReadCheck, My Mac, disable Debug executable for that scheme and Run. Expect exit 0. Run the [barcode procedures](barcode-study/README.md) separately. These experiments compile the current code outside the apps, without a new integration. Preserve the previous practice file and pair if reverting. No public release, vendor subscription, credential change or new company access.
