# Paired product matching checks

December 16, 2026 MST · Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [29 changed source and test files](https://github.com/TheCollectiveMind364/Vision-Eyesight/compare/34062a12e18e32a5a2226ec97b55f5eb0bccddec...88f898bb63461cd05fca234709492a9f4f24ff3f) · [Product behavior and limits](README.md) · [Review pending](HANDOFF.md)

## Developer checks

- [Inputs](../../../../Evaluation/CameraParity/cases.tsv) · [Trace](answers.txt). Swift and Kotlin agreed byte for byte on 466 events. The first 413 were unchanged from the [prior record](../turning-labels/answers.txt). The 53 new events cover improving a weak draft, rejecting a slightly different brand, protecting an edit, rechecking the original code, cross-format recall, asking a tentative question, clearing a covered view and refusing an inventory command. These are session transitions, not 466 separate products.
- [Catalog probe](catalog-check.sh) · [Results](catalog.txt). Two fictional identifiers per platform that missed with a leading zero [before](../turning-labels/barcode-study/catalog.txt) now return the correct single and pack IDs. The truncated code still misses. Wrong company and missing context stop before file access. The broader label ranker can return several candidates. A rank is never proof of identity.
- [Android foreground check](glasses-check.sh) · [18 expected messages and clears](glasses.txt). The real attempt controller, voting code, session selection and file lookup run with synthetic decoded results. The harness substitutes the reader, bitmap, clock, membership record and Compose state. The two fake businesses deliberately have different names for the same barcode. A stale capture, multiple codes, an invalid extra code, a business switch back, no business, cancellation and an eight-second timeout were exercised. The timeout gives options and starts no other camera. This harness does not test the preview filter, physical capture or lifecycle callbacks.
- 84 Swift package tests, 13 targeted JVM tests, 6 delivery guard tests and 18 isolated Swift and 19 isolated JVM catalog and identification tests passed. Suites overlap. The local JVM counter tests substitute the Android clock. Isolated catalog tests use the production lookup files and the existing unit tests with a minimal membership type. The native workflows provide additional integration checks.
- Inventory Bots built for iOS, iOS Simulator and macOS. The signed iPhone development package passed verification before and after extraction. Local compilation of the main iOS app with the Meta frameworks produced an arm64 executable. Its test sources type-checked. No new build was installed on a physical device during these checks.

## Reproduction and failures

Use the recorded source at 88f898bb63461cd05fca234709492a9f4f24ff3f together with this evidence directory. Run from the repository root on macOS with Xcode, Swift, Kotlin targeting Java 17 and a coroutines-core-jvm JAR. These checks use disposable directories and fictional rows. Local tools were Xcode 27.2, Swift 6.4.2, Kotlin 2.2.21 on JDK 25 and coroutines 1.8.0. The phone app sources and common trace were unchanged by the second code commit. The third code commit changes only tests. Both final packages use the third revision.

```sh
record=apps/InventoryBots/Academy/records/2026-12-16/phone-matching
suite=apps/InventoryBots/Evaluation/CameraParity
(cd "$record" && shasum -a 256 -c sha256.txt)
bash "$record/catalog-check.sh" | diff -u "$record/catalog.txt" -
COROUTINES_JAR=/path/to/kotlinx-coroutines-core-jvm.jar bash "$record/glasses-check.sh" | diff -u "$record/glasses.txt" -
bash "$suite/check.sh"
python3 -B "$suite/test_pair.py"
python3 -B "$suite/pair.py" "$(git rev-parse 34062a12)" "$(git rev-parse 88f898bb)"
(cd apps/InventoryBots && swift test --disable-sandbox -j 1)
(cd apps/InventoryBots && for os in iOS 'iOS Simulator' macOS; do
  xcodebuild -project InventoryBots.xcodeproj -scheme InventoryBots -configuration Debug \
    -destination "generic/platform=$os" -derivedDataPath "$(mktemp -d)" \
    CODE_SIGNING_ALLOWED=NO OTHER_SWIFT_FLAGS="-Xfrontend -disable-sandbox" -jobs 2 build
done)
```

The initial replay refused “Please show this label”. Both handlers now accept the request. The local package test initially used a mutating call inside a Swift assertion. A helper fixed that test. The new Android controller harness initially waited on its own timeout instead of the submitted worker. It now waits for the specific job. The local main iOS project build hit package sandbox restrictions, so the offline compiler used the installed SDK and dependency checkout. The first push overlapped the already accepted Android preview changes on main. Moving the new check after the preview decision kept the filter intact. The second push ran the native workflows. No branch integration, history rewriting or live database access was performed.

## Delivery

[Paired mobile delivery](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49969147799), [inventory lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49969147687) and [inventory service tests](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49969147732) passed. Use the [Android workflow](../../../../../../.github/workflows/collective-vision-android.yml) and [iOS workflow](../../../../../../.github/workflows/collective-vision-ios.yml) for the exact native build commands.

The first [Android preview](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49969147957) passed unit tests, debug assembly and 5 Android 16 emulator tests. Those five tests do not establish camera accuracy. Downloaded artifact 17077883356 matched the Actions digest. The extracted APK verified with v2 signing and the same signer as the previous preview. Manifest checks found com.collective.vision.preview, the Counter activity and preview callback. Actions lists expiry at December 24, 2026 03:44 UTC.

The [first simulator run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49969147875) reported one issue. The old repeated-sightings test supplied one fixed UIImage three times. The new stale-frame guard accepted that object only once. We held both packages. [Test-only revision 88f898bb](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/88f898bb63461cd05fca234709492a9f4f24ff3f) renders three separate images in the original three-sighting test. It adds a separate test that reuses the identical image and expects one sighting. Both demand one identified row and zero counted rows. Android now also verifies that three representations of a code with one capture timestamp cannot confirm each other. No application source changed for this retry.

**Final paired preview at 88f898bb.** The [iOS simulator](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49970560708) passed both new image scenarios. XCTest reported 28 tests with no failures. Swift Testing reported 87 tests across 15 suites, with two hardware-only barcode checks skipped. The [Android build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49970560609) passed unit tests, assembly and all five emulator checks. The [paired checks](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49970560725), [isolation lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49970560691) and [inventory service suite](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49970560667) passed. Artifact 17077309912 expires December 24, 2026 03:54 UTC. Its ZIP matched the Actions digest and the signed APK was byte-identical to the earlier build. The preview has a separate signing identity from the main Android app. The signed practice app and verified Android preview were staged locally. No binaries were committed.

[Checks and package hashes](checks.txt) · [Evidence integrity](sha256.txt). Physical phone and glasses results, end-to-end voice, camera handoff and customer readiness remain unverified. USB did not show an iPhone during the final check. Keep these for synthetic testing. Roll back both previews together to a451a9dc if needed, retaining the prior evidence and practice library. A rollback restores the previous recognition limitations.
