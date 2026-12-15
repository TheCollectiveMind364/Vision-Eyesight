# Android face blur: physical-device QA handoff for PR #121

QA only. This is not a privacy specification, a release approval, or proof that faces are reliably blurred. The draft is [PR #121](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/121). The test handset named there is the moto g 2025 64 GB (XT2513V). No physical result is recorded here.

## Baseline to compare

[Android CI run 49402100070](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49402100070) built the APK and passed the emulator job. Its logs show the packaged detector found **33/102 standard drawings (32.4%)** and **6/43 difficult drawings (14.0%)**, with no detector errors. The packaged canary drawing returned one overlapping detection. The PR's published recall floors are 99% standard and 95% difficult. The emulator measurements miss both floors, despite green CI. These are drawings tested with a two-second harness budget, not measurements of real faces or of the live 100 ms gate.

## On a dedicated test handset

Use a private room, printed synthetic portraits, fake product labels, and no people in the camera frame. Use a disposable device or confirm the test install will not replace an app with inventory to preserve: Gradle installs both the app and the instrumentation test APK. No production sign-in, customer data or new telemetry setting is needed. The checkout should be separate from ongoing work.

1. In the separate checkout of the selected #121 revision, record `git rev-parse HEAD` and the Android version. Use `adb devices -l` to make sure the selected serial is the **physical** test phone. Do not put its serial in the report.
2. From `apps/collective-vision-android`, run the existing targeted harness on that device:

   ```sh
   ANDROID_SERIAL=<test-phone-serial> ./gradlew connectedDebugAndroidTest --console=plain \
     -Pandroid.testInstrumentationRunnerArguments.class=com.collective.vision.camera.FaceRecallHarnessAndroidTest
   ```

   Replace the angle-bracket placeholder before running. Prefer one connected test target. Record the fresh `RECALL_REPORT` and `CANARY_RESULT` for this run from the instrumentation/logcat output: use tag filter `adb -s <test-phone-serial> logcat -d -s FaceRecall:I FaceCanary:I` and match timestamps. A skipped harness or missing signal is **not measured**, not a pass. Record raw denominators and timeout/not-ready/error counts.
3. With the same revision and fake targets, separately smoke-test the **glasses preview** and **label-photo OCR**. Try a static synthetic portrait, a portrait entering or leaving frame, and stopping/restarting preview. Note whether preview is blurred, withheld, stale, or shows an unblurred portrait. Note whether the label-only photo can still be read. **Stop if any unblurred portrait is shown.** A withheld frame avoids showing that frame but does not prove detection or usable throughput. No screenshot or video is needed.
4. For a functional offline label-photo check, enable airplane mode. For glasses, check separately with external network access disabled while preserving only the local radios needed for pairing/streaming; if that setup cannot be isolated, record blocked. Neither check substitutes for telemetry review or proves what the app sends while online.
5. Leave the live 100 ms budget and drop-rate targets **unmeasured** unless the live path actually reports frame counts and timings on this phone. Do not derive them from the two-second synthetic harness, a single passing canary, or a stopwatch.

## Results to hand back

| Evidence | Record |
|---|---|
| Checkout, device model and Android version | Commit; model; OS |
| Packaged canary | Detected/overlapping counts, failure, or not measured |
| Synthetic recall | Standard hits/total; difficult hits/total; timeouts/not-ready/errors |
| Glasses preview | Static / motion / restart; any visible miss or stale image |
| Label OCR | Fake label recognized, withheld, or blocked; online / offline |
| Live 100 ms behavior | Device measurements, or not measured |
| Status | Blocked, measured below floor, or evidence ready for Privacy Guardian review |

Do not merge or use this draft around employees/customers based on this checklist. Google Code Scanner's preview is outside this app's blur gate, and the draft does not add an Android phone-camera preview. Treat those paths separately.
