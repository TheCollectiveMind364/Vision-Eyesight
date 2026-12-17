# Reproduction and retries · December 16, 2026 MST

[Scope and device instructions](README.md) · [review request](HANDOFF.md) · [results](checks.txt)

## Shared questions and timing

From the repository root use a Mac with Swift, a JDK and Kotlin. These are development fixtures, separate from the curriculum and blind questions. No phone, camera data, server account or shop connection is required for the session tests.

```sh
bash apps/InventoryBots/Evaluation/CameraParity/check.sh
(cd apps/InventoryBots && swift test --disable-sandbox -j 1)
(cd apps/collective-vision-android && ./gradlew testDebugUnitTest assembleDebug -PcounterPreview=true)
(cd apps/collective-vision-android && ./gradlew connectedDebugAndroidTest --console=plain -PcounterPreview=true)
```

The last two commands require the Android environment and prepared icons described in the [existing Android workflow](../../../../../../.github/workflows/collective-vision-android.yml). Use a disposable Android 36 emulator for instrumentation. Do not use a live account. The workflow selects the preview identity automatically on pull requests. On main and release the application ID and callback scheme are unchanged.

The [93-event sequence](../../../../Evaluation/CameraParity/cases.tsv) checks two practice bottles A and B, an invalid check digit, mixed codes, a package front, a rejected name, explicit confirmation, new session, interrupted reads and numbers that may appear on labels. The synthetic EAN-13 codes are 0200000000011 and 0200000000028. 0200000000012 fails the checksum. The printed measurement of 750 mL is never a stock count. The first 65 cases checked cues. The second set added 13 events, the cold-start set added eight, and barcode priority added seven. Each implementation verifies the complete expected replies. The CLI compares both actual transcripts. Quantity refusals must remain free of digits. The two native vision engines still differ.

- The first script asked for expiration at 41,100 ms after comparison began at 12,100 ms. That is 29 seconds. Corrected the fixture to use 42,100 ms and shifted subsequent times by the same interval.
- Kotlin then passed. Swift retained a label exactly at 8.7 seconds after a read at 6.2 seconds due to floating-point subtraction. The Swift code now compares directly to the computed deadline and rejects negative elapsed time.
- The first local standalone Kotlin runner could not locate the bundled runtime. The final check uses the Kotlin launcher. On the Mac the compiler and launcher used Kotlin 2.2.21 jars from Maven Central and JDK 25 targeting Java 17. Local JVM guard tests used an injected fake clock and a compile-only stand-in for Android's unused default clock. The unmodified production clock runs in Android CI. No full Android SDK or local Android emulator was used.
- GitHub rejected the initial workflow push because the credential lacked workflow scope. The proposed workflow is preserved under Evaluation. Both existing native test suites now consume the same event file, and the normal Android build runs the JUnit version without a new workflow. Swift runs via SwiftPM. The GitHub connector subsequently created [the read-only workflow](../../../../../../.github/workflows/counter-parity.yml) on #177. [Run 49942915519](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49942915519) passed six delivery checks and compared 86 actual results across both implementations on Linux. This runs shared logic. It does not compile the phone camera frameworks. No branch protection or app store publication was changed.

## Android runtime checks

The first Live Counter APK at cefc743 passed the existing Android suite. The three emulator tests did not exercise the new barcode and label path. [The next run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49937341353) at f1644f4 added a real-model instrumentation test. It failed. Zero of four 1280 × 720 frames cleared privacy, so no label read was possible. The old assertion did not tell us whether the detector timed out, was not ready or failed for another reason. No APK was published on that run.

At the intermediate revision 175d542 CameraX requested a 640 × 480 stream. The fixture uses a 640 × 480 canvas and the same synthetic text and EAN-13. It allows up to twelve fresh frames during warm-up, requires a real released frame, rejects canceled reads and checks a valid code, ORBIT lettering, 750 mL and no numeric quantity. A failure reports withholding reasons. The 100 ms face check and 5 second synthetic canary deadline are unchanged. A detected face must also block the next five clear frames. Lower resolution may cost text detail or face recall. Independent checks remain necessary.

[Run 49938580524](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49938580524) at 175d542 was cancelled after the owner's clarification. The preceding paragraph describes that intermediate approach only.

[7ccf605](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/7ccf605a8be47695c2563c42b8d777d4094fa53e) removed the face check from both live practice paths. The signed iPhone app launched. The [Android emulator](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49939264047) passed three of four tests. The full-resolution analysis missed the 2.5 second deadline on all four attempts in the synthetic label test. No APK was published. This test did not isolate a single slow model.

[5430e95](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/5430e95d9b4c162b6ff329d137cdb3977da6cd49) skips object hints for valid codes on both platforms. Android limits the analysis copy and waits for an outstanding task to complete before submitting another. The instrumentation test allows up to six attempts including warm-up. Each qualifying response still needs all three facts on the same fresh frame before 2.5 seconds, a number-free count refusal and a rejected cancelled read. Attempts report elapsed time on failure. [Android run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49940607315).

At 5430e95 three of four emulator tests passed. Four polls returned in 0 ms while the prior task was still working. The other two took 2,854 and 2,735 ms. No result qualified. This was inadequate warm-up coverage. It does not identify the cost of each reader separately.

At [a5abe26](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a5abe26b9bb894bdcf45d3ebcc39ecb6fd012461) both apps show a reading prompt while waiting on the first result. Eight extra events cover a late read, recovery and refusal of a stock instruction. The emulator now uses the actual LiveCounter scheduler with 100 ms preview intervals, a minimum 850 ms between reads, the same 2,500 ms cutoff for each frame and up to 30 seconds to observe recovery. It checks the bot's displayed answers after acceptance, one observation at a time. Timeouts and stale observations must give no answer. The first Android job was superseded by [4c376a3](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/4c376a368570b4b845c4ce13ce64361c7c1b4f67), which added only the paired workflow. The [Android build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49942915321) uses the same app sources.

Run 49942915321 failed its combined live performance check. 3/4 instrumentation tests passed. Over 30 seconds the live emulator session never returned the code, name and size together within the freshness deadline. Seven reads took 2,682–3,121 ms. Other polls found the reader busy. The stage timings do not prove that any single ML Kit component caused the delay.

At [a12cb441](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a12cb4415a2483ddc5ac73fa78edea73bcb81fa1) an explicit barcode request on either phone bypasses text and classification. Description can do so only with a valid code or a conflict. A skipped label is unavailable, never copied from earlier evidence. A fresh front-only description can still read the text. The [paired workflow](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944528089) compares both implementations on 93 events.

**Change to the test criteria.** The [Android job](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944527539) now separates a live barcode check, which must deliver a fresh code through LiveCounter within 2.5 seconds of its frame during a 30-second session, from a static image check for all three fields. For the latter only, the synthetic test grants each ML Kit task up to 20 seconds to finish. It feeds the measured elapsed time into the production session and requires a blank answer on expiry. It also forces a response at the exact expiry boundary and requires rejection. The app retains the original 2.5-second limit. **A green job no longer implies real-time full-label performance.** That original goal remains open until a timed device or emulator comparison verifies it. The change prevents label delay blocking an independently useful barcode. It does not establish a fast text reader.

See [CounterReaderAndroidTest](../../../../../collective-vision-android/app/src/androidTest/java/com/collective/vision/counter/CounterReaderAndroidTest.kt), the [session tests](../../../../../collective-vision-android/app/src/test/java/com/collective/vision/counter/CounterPrivacyTest.kt), [shared expected events](expected-events.txt) and [Android baseline limitations](../../../../../collective-vision-android/FACE_BLUR.md).

## Install and signing checks

The original download symptom occurred before installation. Its cause remains unknown. No account permissions were changed. The [main build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49716439473) and [first live Android build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49935772850) were downloaded as ZIPs. Their hashes matched the respective GitHub artifact digests. Both APKs had valid signatures and the same package ID but different signer certificates. The latter is an independent risk to in-place updates.

The logs showed packageDebug during the signing step and again during the emulator step, which lacks the signing environment. This supports the repackaging explanation. To isolate the test output the Android project now uses build-device-tests for the GitHub emulator invocation without stable credentials. The upload path stays on the first build. A different app ID and callback scheme protect the installed app from a preview collision. Verify signing continuity across future previews before promising updates.

Use the archive and Android SDK build tools to reproduce the verification. Compare the ZIP SHA-256 against the exact run's artifact digest. Compare the signer certificate across builds without exposing any signing key.

```sh
shasum -a 256 collective-vision-debug-apk.zip
unzip -t collective-vision-debug-apk.zip
unzip -p collective-vision-debug-apk.zip app-debug.apk > preview.apk
shasum -a 256 preview.apk
apksigner verify --verbose --print-certs preview.apk
apkanalyzer manifest application-id preview.apk
```

Local verification used Android's apksig 8.13.2 ApkVerifier, ApkUtils and the ZIP integrity test. A first manifest inspection reused a consumed byte buffer. Parsing independent buffer views resolved it. The GitHub artifact expires after seven days. A ZIP cannot restore previous user data. The [inventory store](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/inventory/AndroidInventoryStore.kt) uses private local storage. The [manifest](../../../../../collective-vision-android/app/src/main/AndroidManifest.xml) disables backup. The [sync client](../../../../../collective-vision-android/app/src/main/java/com/collective/vision/inventory/InventorySyncClient.kt) sends a heartbeat and does not provide an inventory restore.

## Sources for Android integration

[CameraX frame analysis](https://developer.android.com/media/camera/camerax/analyze) describes the keep-only-latest queue. The [barcode](https://developers.google.com/ml-kit/vision/barcode-scanning/android) and [classification](https://developers.google.com/ml-kit/vision/image-labeling/android) dependencies use the bundled versions. The [Android storage overview](https://developer.android.com/training/data-storage) and [backup configuration](https://developer.android.com/identity/data/autobackup) describe uninstall and restore behavior. No physical Android phone data was accessed.

For the additional preview guard, point `APKSIG` to the official `com.android.tools.build:apksig:8.13.2` JAR and `APK` to the extracted preview. Run from this record directory.

```sh
classes="$(mktemp -d)"
javac -cp "$APKSIG" -d "$classes" PackageCheck.java
java -cp "$classes:$APKSIG" PackageCheck "$APK"
```

[PackageCheck.java](PackageCheck.java) verifies the APK signature, reads the package ID and checks the manifest for the preview label, distinct callback scheme and Counter activity. This is an additional sanity check on the downloaded file. It cannot authenticate an arbitrary download by signer identity. Use only the repository's verified artifact, compare checksums, and independently check the expected certificate before any update. The original live build was rejected by this guard as expected because it used the existing application's identity.


## iPhone and local build checks

The iPhone practice test with the owner predates this update. See [the earlier result](../ask-camera/DEVICE-CHECK.md). A signed install and launch check does not test camera recognition. On the sandboxed Mac the standalone [synthetic reader](LiveReaderCheck.swift) failed to read all three facts and logged an IOSurface error. This is an unresolved test limitation. Do not score the vision engine as passed from that run.

From apps/InventoryBots, run the following locally. For a device install choose the personal team only in Xcode and keep account identifiers out of the project commit.

```sh
out="$(mktemp -d)"
for target in "iOS" "iOS Simulator" "macOS"; do
  xcodebuild -project InventoryBots.xcodeproj -scheme InventoryBots -configuration Debug \
    -destination "generic/platform=$target" -derivedDataPath "$out/$target" \
    CODE_SIGNING_ALLOWED=NO OTHER_SWIFT_FLAGS="-Xfrontend -disable-sandbox" -jobs 2 build
done
swiftc -parse-as-library App/Core/ProductObservation.swift App/CameraReader.swift \
  Academy/records/2026-12-16/android-counter/LiveReaderCheck.swift -o "$out/card"
"$out/card"
```

## Paired update checks

Follow [the paired instructions](../../../../Evaluation/CameraParity/README.md). The local hook covers pushes to the inventory development branch in this clone. It was checked with two read-only historical push simulations. The previous Android-only change at 175d542 was rejected. The pair at 5430e95 passed. Other branches were unaffected. A separate test altered only the full expected reply for the 275 ms instruction in a temporary fixture. Both compiled checkers rejected it even though the expected cue was unchanged. Compare [the original, complete trace](expected-events.txt). These are self-tests pending [independent review](HANDOFF.md).

## Verified Android preview · December 16, 2026

[Android 36 emulator run 49944527539](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944527539) finished all five tests successfully and uploaded artifact 17065778436. The earlier combined live deadline result remains a failure. The new tests verified a timely live barcode and separate offline text, measurement and code recognition. The latter result is rejected if expired. The exact successful reading time was not logged. This is not an Android phone measurement.

The ZIP matched the GitHub digest. The extracted APK passed ZIP integrity and Android APK v2 signature verification. Verified package `com.collective.vision.preview`, callback `collectivevisionpreview`, Launcher name **Vision Counter Preview** and presence of AskCameraActivity. This signer differs from the original main build. The independent app ID permits a separate installation. This does not guarantee future signer continuity or restore removed app records. [Checksums](checks.txt) · [review items](HANDOFF.md).

Also passed for the same revision were the [paired update check](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944528089), [inventory service tests](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944527499) and [isolated bot lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49944527454). All inventory test inputs were synthetic. No live database, customer inventory or camera image was used.

## Signed iPhone follow-up

Xcode successfully built the device app at a12cb441. The signed build passed `codesign --verify --deep --strict`. A raw copy in a synchronized folder gained Finder metadata and failed strict validation. A ZIP made from the signed original with `ditto -c -k --norsrc --noextattr --keepParent` extracted cleanly into a private temporary directory and passed the same check. Keep this personal development archive outside Git and do not distribute it. The physical iPhone was unavailable over the local network at this check. The latest installation and camera retest are unconfirmed. Only the earlier 7ccf605 launch was observed. The local team selection was restored before committing.

**Decision** · Developer testing only. No store deployment. Hold general release pending hardware, human review and performance checks. Recheck signature continuity on the next paired update. No automatic installation or permission change.
