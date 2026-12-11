# Collective Vision — Meta Wearables Support Matrix

**Scope:** All Meta AI-glasses device families currently listed by Meta for the Wearables Device Access Toolkit (DAT), on both native iOS and Android apps.

**Source of truth:** Meta's [Wearables FAQ](https://developers.meta.com/wearables/faq/) and [Device Access Toolkit overview](https://developers.meta.com/wearables/device-access-toolkit/). Re-check these before every SDK upgrade or device-family release; Meta can add SKUs and change capability availability.

## Supported device families

Meta's current DAT portfolio lists:

| Device family | Display | Camera / photo | Speech / audio | Motion / inputs | Collective Vision target |
|---|---|---|---|---|---|
| Ray-Ban Meta Gen 1 | No in-lens display | Capability-dependent DAT support | Capability-dependent DAT support | Capability-dependent DAT support | Supported-family target |
| Ray-Ban Meta Gen 2 | No in-lens display | Capability-dependent DAT support | Capability-dependent DAT support | Capability-dependent DAT support | Initial physical test target |
| Meta Ray-Ban Display | Yes | Capability-dependent DAT support | Capability-dependent DAT support | Display/input features where exposed | Display-capable target |
| Oakley Meta HSTN | No in-lens display | Capability-dependent DAT support | Capability-dependent DAT support | Capability-dependent DAT support | Supported-family target |
| Oakley Meta Vanguard | No in-lens display | Capability-dependent DAT support | Capability-dependent DAT support | Capability-dependent DAT support | Supported-family target |
| Future Meta SKUs | Unknown until listed and exposed by DAT | Runtime discovery required | Runtime discovery required | Runtime discovery required | Add without changing app UI contract |

**Important:** This table identifies device families in Meta's current supported portfolio; it is not a promise that every capability works on every model, firmware, region, phone, or SDK release. Never infer a feature from the product name alone. The connected device's actual DAT capability and permission state is authoritative.

## Capability model

Collective Vision must treat these as independent capabilities, not one all-or-nothing "glasses connected" flag:

- Device discovery, registration, connection, session lifecycle
- Camera stream and frame delivery
- Still-photo capture
- Speech recognition / voice invocation
- Microphone and audio input/output, only where the current SDK/device combination exposes it
- In-lens display rendering and display lifecycle
- Touch, button, gesture, text-input, and focus events
- Motion / IMU streams
- Device state, availability, permissions, and recoverable errors

A camera-only or displayless pair must remain fully usable for the capabilities it exposes. Missing display support must not block camera or audio workflows. Display UI must never be shown as available unless the active device and SDK report it.

## Two separate Meta development paths

1. **Native mobile companion integration:** Use Meta Wearables DAT in both the iOS and Android Collective Vision apps. Meta states that one toolkit supports both display and displayless glasses.
2. **Standalone Display web apps:** Meta documents a separate HTML/CSS/JavaScript web-app path for Meta Ray-Ban Display. This is not a replacement for the iOS/Android DAT adapters and is not required for the first Collective Vision hardware milestone.

The Collective Vision mobile apps should use DAT for the common companion-app path. A future standalone Display web experience may be added as a separate, optional package.

## Simulator limitation

Meta says Mock Device Kit can simulate pairing, state, permissions, and media without physical hardware, but the current Mock Device Kit does **not** support display glasses. Therefore:

- Use Mock Device Kit for supported non-display lifecycle, permission, camera, speech, input, and motion scenarios where the SDK provides them.
- Mark display UI and display-device interactions as **physical-device test required** until Meta provides a display-capable simulator.
- Never mark the complete portfolio verified because a non-display mock test passed.

## Platform requirement

Every shared capability has a platform-neutral contract and a native implementation:

- iOS: Swift / SwiftUI app, Meta's official iOS DAT Swift Package.
- Android: Kotlin app, Meta's official Android DAT Maven artifacts.
- Same user consent, visible state, error meaning, stop behavior, privacy policy, and acceptance criteria on both platforms.
- Native API details may differ. Do not attempt to share a binary SDK or convert one platform app into the other.

## Versioning and support policy

- Pin the iOS and Android DAT versions independently to verified compatible releases.
- Record app version, OS version, DAT SDK version, glasses model/SKU, firmware, Meta AI app version, region, and enabled capabilities for each test.
- Check the official changelog and sample before upgrading.
- A newly announced model is **planned / not verified** until DAT exposes it and the test matrix passes.
- If a model is unsupported, show a clear unsupported-device message; do not silently fall back to an unsafe or undocumented pairing route.

## First physical test device — owner-confirmed

- Model: **Ray-Ban Meta Wayfarer (Gen 2)**.
- Delivery estimate supplied by owner: **Expected today, Friday, December 11, 2026** (updated from prior December 22 estimate).
- Initial validation target: native Collective Vision apps on both iOS and Android.
- Status: **Expected today / not yet received**. Pairing, firmware, DAT discovery, capabilities, and physical tests remain unverified.
- Privacy: device serial and shipment tracking identifiers are intentionally excluded from this public repository.

## Verification status at creation

- Android DAT 1.1.0 core/camera integration is present in the repository; physical connection and Mock Device Kit acceptance remain outstanding.
- iOS still uses the simulated glasses adapter; the official iOS DAT package has not yet been integrated into that app.
- No Meta display-glasses capability is claimed as implemented.
- No model family is considered physically verified until evidence is recorded in the real-device matrix.
