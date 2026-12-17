# Paired practice profile checks · December 16, 2026 MST

Codex · [e6263f6c](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/e6263f6c36ec5a9228d0592e643128aeea5fa36a) · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [safe output](checks.txt) · [file digests](sha256.txt)

## Verified locally

- Both session runners gave identical complete replies on [152 scheduled events](../../../../Evaluation/CameraParity/cases.tsv). [Actual trace](answers.txt). The original 93 were retained. The 59 new steps use temporary on-disk profiles, reload after closing, check two codes sharing a label, require fresh confirmation after a changed size, verify session and saved behavior, check count refusal and forget by barcode. This measures the tested logic, not an accuracy rate on new camera images.
- Swift Testing passed 80 tests in 16 suites. The local Kotlin runner passed 9 JUnit tests using the production pure Kotlin logic and an injected clock for legacy code. The shared cases also run inside those suites. Do not add the denominators. Tests include stale writers, unreadable and duplicate data, session-only and post-stop saves, conflicting measurements and an Android practice access change. No real company, live database or blind question was used.
- The [capacity test](capacity.sh) filled independent synthetic files with 128 profiles. Both readers refused an extra entry, removed one exact profile, accepted a new code, reloaded successfully and wrote byte-identical 5,280-byte libraries. Real sizes vary.
- Generic iOS, Simulator and macOS builds passed. The camera code passed Swift 6 typechecking for arm64 iOS. Xcode built the signed iPhone app without installing it. The profile UI string was present and the signature verified before and after archiving. Team settings were restored. A hardware run and independent review are pending.

## Reproduce

From the repository root with Swift 6.4.2, Xcode 27.2, Kotlin 2.2.21 and a JDK targeting Java 17. The local JDK was 25. The Android job uses JDK 17. Run the suites sequentially. The native Android commands require a prepared SDK, icons and an Android 36 test emulator as described in the [existing workflow](../../../../../../.github/workflows/collective-vision-android.yml). The [prior record](../android-counter/CHECKS.md) documents generic Xcode builds and APK inspection.

```sh
suite=apps/InventoryBots/Evaluation/CameraParity
python3 -B "$suite/test_pair.py"
python3 -B "$suite/pair.py" "$(git rev-parse 758d9bfe)" "$(git rev-parse e6263f6c)"
bash "$suite/check.sh"
bash apps/InventoryBots/Academy/records/2026-12-16/practice-profiles/capacity.sh
(cd apps/InventoryBots && swift test --disable-sandbox -j 1)
(cd apps/collective-vision-android && ./gradlew testDebugUnitTest assembleDebug -PcounterPreview=true)
(cd apps/collective-vision-android && ./gradlew connectedDebugAndroidTest -PcounterPreview=true)
```

The first Swift draft inferred a nested optional in the packaging hint. Explicit string comparison corrected it. Swift Testing initially rejected mutating calls inside its macros. Storing the results before asserting fixed the test compilation. No acceptance criterion was removed. The session-only name, close, late-read and count safeguards remain covered.

## Release limits

These are author checks and automated builds. The [device and isolation review](HANDOFF.md) remains open. Full live text speed, cross-device sync, model training, appearance-only identity, company rollout and real-world recognition accuracy were not validated. Stock, service permissions and cloud schemas did not change.

## GitHub and package verification · December 16, 2026 MST

All four jobs passed for the tested app revision. The [paired phone check](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49950052867) passed six guard tests and the shared event replay. The [Android build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49950052810) passed the unit build and five Android 16 emulator tests. The [isolation lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49950052965) and [service database tests](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49950052857) passed on test infrastructure.

The emulator tests separate the live barcode read from the static text and size read. Passing does not establish full-label recognition within the 2.5-second live window or prove the new on-screen controls on physical phones.

I downloaded artifact 17068179408 and checked its ZIP against GitHub's digest, the extracted APK for archive integrity and v2 signature, the preview package and camera activity, and signing continuity with the previous preview artifact 17065778436. The preview has a separate app ID from the original app. GitHub lists expiration as December 23, 2026 at 6:28 pm MST. The [download instructions](README.md) apply while the artifact is available.

- ZIP SHA-256 `5bb41d979571e008c82cd29dbc85afbb5ce68c5ebf308361cb728a82d187ef6e`
- APK SHA-256 `d67afa524ed639dba4ccf1309266a82424aea0834381838c1a36202f44cfa413`

After extracting the ZIP, use `shasum -a 256 app-debug.apk` to compare the APK with the second digest. The signed personal iPhone build and both mobile binaries stay outside version control.
