# iOS Meta Wearables DAT implementation notes

## Current increment

The iOS glasses boundary now exposes a runtime capability snapshot. Capability states are independent and fail closed: an unknown capability is never treated as available. The mock adapter advertises only the camera stream it simulates; it does not claim real photo, microphone, audio, display, touch, gesture, or motion support.

This is a platform-neutral app contract, not a claim that the Meta SDK is already connected.

## Official SDK source and version

- Official SDK: https://github.com/meta/meta-wearables-dat-ios
- Official sample: https://github.com/meta/meta-wearables-dat-ios/tree/main/samples/CameraAccess
- Official API reference: https://wearables.developer.meta.com/docs/reference/ios_swift/dat/latest
- SDK release observed during implementation: 1.1.0 (Swift Package Manager).

Meta's current CameraAccess sample configures `Wearables`, obtains `Wearables.shared`, starts registration through `WearablesInterface.startRegistration()`, monitors `devicesStream()`, creates a `DeviceSession`, adds a `Camera`, and starts/stops its stream. The app integration must follow the current official sample/API reference rather than guessing SDK signatures.

## Toolchain gate before adding the package

The current Collective Vision Xcode project is set to Swift 6.0 and iOS 18.0. Meta's current CameraAccess sample README lists Xcode 26.4, Swift 6.3, and iOS 17.2+ as its prerequisites. Before wiring the package into the app target, align the CI/Xcode toolchain with the supported sample environment and run a clean simulator build. Do not add an SDK dependency while the repository's compiler/toolchain compatibility is unresolved.

## Required native adapter sequence

1. Add the official Swift package `https://github.com/meta/meta-wearables-dat-ios` to the iOS app target and link only the products needed for the first milestone (`MWDATCore` and `MWDATCamera`).
2. Configure the SDK once at app startup and expose registration state separately from device-session state.
3. Implement a native adapter that monitors device availability and compatibility, starts registration only after an explicit user action, and creates a device session only when the user starts Vision.
4. Check the SDK's camera permission state; explain and confirm any app switch to Meta AI before requesting permission.
5. Start a camera stream only after session start and permission grant. Convert SDK frames using the official sample's documented frame path.
6. Stop the stream on Pause Vision, stop the session on Close Eyes/backgrounding, and never leave frame delivery running behind a hidden preview.
7. Populate capability states from the connected device's runtime SDK information and permission state. Never infer display/audio/gesture/motion support solely from a product name.
8. Keep MockDevice and physical glasses acceptance separate. A successful simulator build is not proof of registration, pairing, or physical camera streaming.

## Credentials and privacy

- Developer Mode is the first development path; follow Meta's current sample setup.
- Registered-app credentials, client tokens, signing material, device serials, and shipment tracking identifiers must remain out of source control and CI logs.
- Do not capture, upload, record, or send camera/audio data to a backend without a separate explicit user action and a reviewed privacy design.
- Keep analytics/privacy configuration aligned with Meta's current SDK documentation and The Collective's privacy requirements.

## First physical target

The first planned physical validation target is Ray-Ban Meta Wayfarer (Gen 2). Record only the model, firmware/app/SDK versions, OS versions, capability results, and redacted test outcomes in the repository. Keep device and shipment identifiers private.
