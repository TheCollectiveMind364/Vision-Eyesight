# Paired product name review checks

December 16, 2026 MST · Codex · [App commit 88612ec9](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/88612ec928e5a87c638ad97b7c1f5c3b34d330d9) on ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Policy](../../../../../../AGENTS.md) · [Review requested](HANDOFF.md)

## Observed results

- Both [session runners](../../../../Evaluation/CameraParity/check.sh) produced byte-identical replies on [258 synthetic events](../../../../Evaluation/CameraParity/cases.tsv). All 152 earlier replies were unchanged. The 106 new steps cover name order, movement, explicit edits, failed verification, matching codes, pending and late frames, interruptions, close and reopen, expiry, retry, session-only confirmation and stock refusal. [Answer trace](answers.txt) · [Checks and digests](checks.txt) · [Record integrity](sha256.txt)
- 82 Swift tests and 11 local JVM tests passed. The local JVM check uses the production Kotlin state machines, JUnit and a clock stand-in for Android. Six pairing guard tests passed. The sessions run inside these suites as well. Do not add the totals. [GitHub pairing replay](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49955065658), [isolation lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49955065623) and [service database tests](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49955065652) passed.
- Generic iOS, iOS Simulator and macOS builds passed. The signed iPhone development build matched the previous development team and bundle. The signature passed before and after extraction. The new picker text was present in the binary. No signing secrets are in this record.
- The [Android 16 job](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49955065711) passed including the native unit build and five emulator tests. The existing instrumentation separates live barcodes from static text. It does not tap the new picker or measure physical device speed. Downloaded ZIP 17071223078 matched GitHub. The extracted APK passed archive and v2 signature checks, matches the previous preview signer and contains the separate preview package and camera activity. Artifact expiration is scheduled for December 23, 2026 at 7:02 pm MST.
- I tested [three fictional labels](LabelReadCheck.swift) through the production Apple Vision reader. My initial command-line attempt returned 0/3 with an IOSurface diagnostic. Xcode's first launch hung during debugger setup. After stopping that attempt, I used the same sources in a temporary Mac scheme with **Debug executable** off. The console reported model resource warnings, then 3/3 correct first suggestions and 330 mL. Two labels had deliberate spelling errors. This is a small controlled test of flat lettering, not a curved bottle, a speed benchmark or a new-product accuracy estimate.
- The first local cross-platform replay used an executable filename identical to an iOS build directory on a case-insensitive disk. Renaming the temporary output fixed the link error. No assertion was changed. No screenshot, scanned identifier, photo or customer data was added to the repository.

## Reproduce

Use a clean checkout of this record with app sources matching 88612ec9. The record was completed after testing. On this Mac the environment was macOS 27.2.1, Xcode 27.2, Swift 6.4.2 and Kotlin 2.2.21 targeting Java 17. GitHub used JDK 17. The local JVM used JDK 25. The Android commands need the SDK and generated icons from the [workflow](../../../../../../.github/workflows/collective-vision-android.yml).

```sh
suite=apps/InventoryBots/Evaluation/CameraParity
record=apps/InventoryBots/Academy/records/2026-12-16/label-review
python3 -B "$suite/test_pair.py"
python3 -B "$suite/pair.py" "$(git rev-parse ad4355cf)" "$(git rev-parse 88612ec9)"
bash "$suite/check.sh"
(cd "$record" && shasum -a 256 -c sha256.txt)
(cd apps/InventoryBots && swift test --disable-sandbox -j 1)
(cd apps/collective-vision-android && ./gradlew testDebugUnitTest assembleDebug -PcounterPreview=true)
(cd apps/collective-vision-android && ./gradlew connectedDebugAndroidTest -PcounterPreview=true)
bash "$record/reader-check.sh"
```

Open the temporary Package.swift printed by the last command in Xcode. Choose LabelReadCheck, My Mac, Run. Expect three exact names and printed sizes and exit code zero. See [prior build commands](../android-counter/CHECKS.md) for generic platforms. Use local personal signing for the iPhone. Do not commit team settings or binaries.

## Review and preservation

The camera adapters add vertical position to accepted OCR lettering. Swift [core](../../../../App/Core/ProductObservation.swift), [suggestions](../../../../App/Core/PracticeProfiles.swift) and [screen](../../../../App/AskCamera.swift) correspond to Android [core](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/LiveCounter.kt), [suggestions](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/PracticeProfiles.kt) and [screen](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter/AskCameraActivity.kt). Both libraries keep the previous file format. To roll back, use the prior paired picker without uninstalling the apps. Preserve existing profiles and keep customer use blocked. Live database, cloud roles, company inventory and model weights did not change.
