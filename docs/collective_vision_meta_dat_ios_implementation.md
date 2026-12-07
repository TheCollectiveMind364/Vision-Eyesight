# iOS Meta Wearables DAT implementation notes

## Current increment

The iOS glasses boundary exposes a runtime capability snapshot. Capability states are independent and fail closed: an unknown capability is never treated as available. The mock adapter advertises only the camera stream it simulates; it does not claim real photo, microphone, audio, display, touch, gesture, or motion support.

This is an app contract, not a claim that Meta DAT is already connected.

## Official SDK status and references

- Official SDK: https://github.com/meta/meta-wearables-dat-ios
- Official CameraAccess sample: https://github.com/meta/meta-wearables-dat-ios/tree/main/samples/CameraAccess
- Official API reference: https://wearables.developer.meta.com/docs/reference/ios_swift/dat/latest
- Official setup guidance: https://github.com/meta/meta-wearables-dat-ios/blob/main/AGENTS.md

Meta's current repository describes DAT as a developer-preview SDK. Its CameraAccess sample requires iOS 17.2+, Xcode 26.4+, and Swift 6.3+. The sample supports registration, live camera streaming, photo capture, and optional sound-in-video, and demonstrates MockDeviceKit simulator testing. Public App Store distribution must not be assumed; confirm the current Meta release-channel and publishing terms before planning a public release.

Use the SDK's current public APIs, not older/incorrect API spellings. The current entry point is `try Wearables.configure()` at app launch, followed by `Wearables.shared.startRegistration()` after an explicit user action. The app must also forward only Meta AI callback URLs containing the `metaWearablesAction` query item to `Wearables.shared.handleUrl(_:) `. Device sessions are created with `createSession(deviceSelector:)`; the SDK's `DeviceSession.start()`, camera attachment, and stream lifecycle are synchronous where documented, while registration and URL handling are async/throwing. Follow the official sample and API reference for exact types and listener lifetimes.

## Toolchain and CI gate

The existing iOS project uses Swift 6.0 and targets iOS 18.0. Its former `macos-15` runner selected Xcode 16.4, which is below Meta's documented Xcode 26.4 / Swift 6.3 minimum.

The iOS workflow has now been moved to the supported GitHub-hosted `macos-26` arm64 runner and prints the selected Xcode and Swift versions. The official GitHub runner image includes Xcode 26.4.1 and newer, satisfying Meta's stated minimum. This CI change must pass before the SDK package is added. Do not lower the app's iOS deployment target simply because Meta's minimum is lower; keep the app's existing iOS 18.0 target unless a separate product decision changes it.

## Native adapter implementation sequence

1. Add the official Swift package `https://github.com/meta/meta-wearables-dat-ios` through Swift Package Manager and link `MWDATCore` and `MWDATCamera` to the iOS app target.
2. Add the required Meta callback URL scheme and DAT Info.plist configuration. Keep the URL scheme and `MWDAT.AppLinkURLScheme` in sync.
3. Add the documented Bluetooth LE background/usage entries, Local Network permission/Bonjour entries, Hotspot Configuration capability, and Access Wi-Fi Information entitlement needed for the SDK's BLE setup and Wi-Fi camera stream. Review existing app entitlements first; do not overwrite unrelated capabilities.
4. Call `Wearables.configure()` once at app launch and safely handle Meta AI callback URLs.
5. Expose registration state separately from device-session state. Start registration only after an explicit user action; do not silently launch Meta AI.
6. Implement a native adapter that monitors available devices and compatibility, creates a session only when the user starts Vision, and handles permission/firmware/update errors without claiming a connection prematurely.
7. Attach the camera capability and start its stream only after session start and permission grant. Convert frames using the official `VideoFrame` API and documented image conversion path; retain listener tokens for the required lifetime and process frames off the main thread where appropriate.
8. Stop frame delivery on Pause Vision. End the session on Close Eyes and when the app backgrounds, following the CameraAccess lifecycle.
9. Populate capability states from runtime SDK/device information and permission state. Never infer display/audio/gesture/motion support solely from a product name.
10. Add MockDeviceKit tests for discovery, registration, permissions, stream start/stop, and teardown. Keep simulator MockDevice acceptance and physical-glasses acceptance as separate gates.

## Privacy, credentials, and distribution

- Developer Mode is the first development path. Follow Meta's current sample setup.
- For Developer Mode, Meta's current guidance allows the app ID to be omitted/zero/unexpanded. For release channels, credentials come from the Wearables Developer Center and must be supplied through protected build settings or CI secrets, never committed.
- Device serials, shipment tracking identifiers, signing material, client tokens, and credentials must remain out of source control and CI logs.
- Meta states its SDK may collect device/app communication information. Review the SDK analytics configuration and privacy policy; the SDK supports opting out via `MWDAT.Analytics.OptOut = true`. Make and document an explicit privacy decision before enabling it.
- Do not capture, upload, record, or send camera/audio data to a backend without a separate explicit user action and a reviewed privacy design.
- Confirm Meta's current developer-preview release-channel and publishing restrictions before any public distribution.

## First physical target

The first planned physical validation target is Ray-Ban Meta Wayfarer (Gen 2). Record only the model, firmware/app/SDK versions, OS versions, capability results, and redacted test outcomes in the repository. Keep device and shipment identifiers private.
