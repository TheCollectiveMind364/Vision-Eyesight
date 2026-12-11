# Collective Vision — Meta Wearables Real-Device Readiness Plan

**Goal:** Prepare both native mobile apps for every Meta glasses family currently supported by Meta DAT, then verify each family on real hardware.

**Companion documents:**
- [Supported model and capability matrix](collective_vision_meta_wearables_support_matrix.md)
- [Cross-platform adapter contract](collective_vision_meta_wearables_cross_platform_contract.md)
- [Android app](../apps/collective-vision-android/README.md)
- [iOS app](../apps/collective-vision-ios/README.md)

## Current repository baseline

| Area | Current evidence | Remaining gate |
|---|---|---|
| Android app | Native Kotlin app; DAT 1.1.0 core/camera dependencies and camera-session path are present; CI and owner-reported phone install are documented in the app README | Run current-head build/tests; complete Mock Device Kit tests; verify pixel format and real device behavior |
| iOS app | Native SwiftUI app and `GlassesAdapter` protocol; simulated adapter drives current UI | Add Meta iOS DAT Swift Package and real adapter; implement registration, callback/deep-link handling, capability discovery, and tests |
| Shared capability model | Existing app-level session state is minimal and camera-centric | Add independent per-capability discovery, permission, and stream state on both platforms |
| Display glasses | Meta lists Ray-Ban Display in the DAT portfolio | Display behavior must be verified on physical display hardware; current Mock Device Kit does not support display glasses |
| Other Meta families | Meta lists Ray-Ban Gen 1/2 and Oakley Meta HSTN/Vanguard | Test each family/SKU/firmware combination; no inferred compatibility |
| Hive/backend | Separate gateway work exists | Do not send camera/audio data until authentication, consent, retention, and transmission review pass |

## Work packages

### WP0 — Developer account and app registration

- [ ] Confirm the Collective developer organization and project access with the authorized account holder.
- [ ] Confirm separate iOS and Android app configurations / identifiers as required by Meta Developer Center.
- [ ] Confirm the app's registered identifiers match the actual Xcode bundle ID and Android application ID.
- [ ] Keep application IDs, client tokens, and signing material in local secret configuration; never commit them.
- [ ] Verify Meta AI app installation, account region, glasses pairing, firmware, and Developer Mode for each test pair.
- [ ] Record the official DAT SDK version selected for each platform and the Meta AI app minimum version.

**Gate:** Registration and local developer configuration succeed without secrets in Git.

### WP1 — Platform-neutral capability contract

- [ ] Adopt `collective_vision_meta_wearables_cross_platform_contract.md`.
- [ ] Implement typed device descriptors, independent capabilities, per-capability permission state, stream state, and typed errors.
- [ ] Keep Meta SDK types inside the platform adapters.
- [ ] Add a shared feature matrix showing iOS and Android implementation/test status.
- [ ] Make unsupported capability states visible in the UI.

**Gate:** Contract tests and app-level state tests pass on both platforms.

### WP2 — Android DAT completion

- [ ] Keep the current Android DAT 1.1.0 integration as the known starting point; verify current official release/changelog before changing versions.
- [ ] Add DAT modules only for features being implemented: core, camera, display, inputs, motion, speech, and Mock Device Kit as appropriate.
- [ ] Implement runtime capability and permission discovery, rather than model-name assumptions.
- [ ] Add a fake adapter / deterministic tests for errors, unavailable features, denied permissions, device switching, and teardown.
- [ ] Run Meta Mock Device Kit camera/session/permission tests.
- [ ] Validate YUV plane layout, row/pixel stride, rotation, color, and preview performance; the existing I420 assumption remains unverified.
- [ ] Verify the app's stop control and background shutdown behavior.

**Gate:** Current CI build/tests pass and the documented Mock Device Kit matrix passes. This does not count as physical-device verification.

### WP3 — iOS DAT integration

- [ ] Add Meta's official `https://github.com/meta/meta-wearables-dat-ios` Swift Package to the existing iOS app.
- [ ] Confirm the current stable package release and API from Meta's official sample/docs before coding; do not copy stale preview-era method names from old setup notes.
- [ ] Configure required `MWDAT` Info.plist values through local build settings / secure configuration, not committed secrets.
- [ ] Implement registration, app-link / URL callback handling, device discovery, session lifecycle, permission handling, and capability discovery.
- [ ] Implement a `MetaDATGlassesAdapter` behind the existing `GlassesAdapter` protocol; keep `MockGlassesAdapter` for simulator tests.
- [ ] Add adapter tests for success, denial, unavailable device, stream interruption, repeated start/stop, and teardown failure.
- [ ] Run iOS simulator tests, then physical iPhone + glasses tests.

**Gate:** iOS app builds/tests with the official package and passes mock-supported workflows. Display workflows remain a physical-device gate.

**Important:** `docs/ios_dat_setup.md` contains earlier setup notes. Reconcile any API method names and configuration details against the current official iOS SDK sample before implementation.

### WP4 — Model-family physical verification

Create a separate evidence record for every physical pair tested. At minimum, cover:

- [ ] Ray-Ban Meta Gen 1
- [ ] Ray-Ban Meta Gen 2
- [ ] Meta Ray-Ban Display
- [ ] Oakley Meta HSTN
- [ ] Oakley Meta Vanguard
- [ ] Each newly supported SKU added by Meta

For each available model, run the same test on iOS and Android where supported:

1. Pair using Meta's official app and enable Developer Mode for development.
2. Confirm the app is registered / authorized and discovers the expected device.
3. Record device family, exact SKU, firmware, Meta AI app version, phone model, OS version, DAT version, and region.
4. Verify connect, session start, and clean disconnect.
5. Verify every capability the device reports; explicitly record unsupported capabilities.
6. Verify permission denial and later grant.
7. Verify interruption, device removal, app background, recovery, and repeated start/stop.
8. For display models, verify rendering, text/input/focus events only if exposed by that model and SDK.
9. Confirm no frames/audio are acquired or transmitted after stop.
10. Attach redacted logs/screenshots/video as evidence; never include serials, tokens, or personal account data.

**Gate:** A model is marked **Verified** only after both platform results and evidence are recorded. A mock result is labeled **Simulated**, not Verified.

### WP5 — Privacy, security, and Hive data path

- [ ] Keep camera/microphone acquisition off until the user explicitly starts the relevant feature.
- [ ] Show clear LIVE / microphone / display / transmission states and an always-available stop action.
- [ ] Keep local preview separate from cloud transmission.
- [ ] Require explicit user confirmation for each new data-sharing purpose.
- [ ] Add authenticated TLS transport, authorization, rate limits, retention/deletion rules, audit IDs, and cancellation before any camera/audio data leaves the phone.
- [ ] Keep AI provider credentials server-side.
- [ ] Obtain applicable legal/privacy review before workplace or public pilots.

**Gate:** Security and privacy review passes before production data transmission.

## First physical test booking — owner-confirmed

The first planned physical test unit is **Ray-Ban Meta Wayfarer (Gen 2)**.

**December 11, 2026 update:** Physical unit has been received. Pairing and DAT testing are delayed because the Android phone (Duo) is currently in for repair. Status: **Received / not yet paired / not physically tested**. Once the phone is available, complete Meta AI pairing, Developer Mode, first session, and live preview. Record firmware, phone/OS, Meta AI app, DAT SDK, region, discovered capabilities, and redacted test evidence after setup. Do not store serial numbers, tracking identifiers, account details, or tokens in this repository.

## Real-device evidence template

Copy one record per physical device and platform:

| Field | Value |
|---|---|
| Platform / app version | Pending |
| Phone model / OS | Pending |
| Glasses family / exact SKU | Pending |
| Firmware version | Pending |
| Meta AI app version / region | Pending |
| DAT SDK version | Pending |
| Registration / Developer Mode | Pending |
| Capabilities reported by DAT | Pending |
| Permissions tested | Pending |
| Connect / session / disconnect | Pending |
| Camera / photo result | Pending / Not supported |
| Speech / audio result | Pending / Not supported |
| Display / inputs result | Pending / Not supported |
| Motion result | Pending / Not supported |
| Interruption / recovery / stop | Pending |
| Evidence location (redacted) | Pending |
| Result | Not tested |

## Status vocabulary

- **Planned:** Not implemented.
- **In progress:** Code or configuration work has started.
- **Built:** Compiles; no device claim implied.
- **Simulated:** Passed a mock-device test; no physical-device claim implied.
- **Verified:** Passed on the named physical model and platform with evidence.
- **Blocked:** A documented external dependency prevents progress.

## Current readiness conclusion

The Android app is closer to hardware readiness because its DAT camera/session integration is already present. The iOS app still needs its native DAT adapter. Neither platform is yet certified across all listed model families. The next safe milestone is to complete the shared capability contract, integrate iOS DAT, complete Android/iOS mock-supported tests, then run the per-model physical matrix. No serial number or hardware credential is required in source control.
