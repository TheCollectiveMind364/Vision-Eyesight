# Collective Vision — Cross-Platform Meta Glasses Adapter Contract

**Purpose:** One device-capability contract for every supported Meta glasses family, implemented independently in native iOS and Android code.

This contract extends the existing platform parity rule in `docs/COLLECTIVE_VISION_PRIMARY_IPHONE_AND_PLATFORM_PARITY.md`. It does not replace the official Meta DAT APIs.

## Architecture

```
Meta glasses (any supported family / SKU)
          |
          | official Meta Wearables DAT
          |
   +------+-------------------------+
   |                                |
iOS native adapter             Android native adapter
Swift / DAT SPM                Kotlin / DAT Maven
   |                                |
   +---------------+----------------+
                   |
       Platform-neutral app contract
       - device identity (opaque)
       - model / family metadata
       - capabilities and permissions
       - session and stream states
       - events and typed errors
       - user consent / stop controls
                   |
          Collective Vision UI
                   |
       Optional, approved Hive services
```

The adapter is the only layer allowed to call Meta DAT. UI, inventory, and Hive service code must not import Meta SDK types.

## Required domain types

Implement equivalent Swift and Kotlin types for:

- `GlassesDeviceDescriptor`: opaque local device ID, vendor, family, model/SKU when exposed, firmware when exposed, and connection state. Do not use a serial number as a UI identifier or place it in logs.
- `GlassesCapabilities`: independent booleans / typed availability values for camera stream, photo capture, speech, microphone, audio output, display, inputs/gestures, and motion.
- `GlassesPermissionState`: unknown, not requested, granted, denied, restricted, or unavailable, scoped to each capability.
- `GlassesSessionState`: disconnected, discovered, connecting, connected, session starting, active, stopping, disconnected, or failed.
- `GlassesStreamState`: inactive, starting, streaming, stopping, interrupted, or failed, separately for each stream type.
- `GlassesEvent`: device changes, permission changes, frame/photo delivery, speech results, audio events, display/input events, motion samples, and recoverable errors.
- `GlassesError`: stable app-level error category, safe user message, retryability, and diagnostic code. Never expose raw tokens or sensitive SDK payloads.

Represent unsupported, unavailable, denied, and temporarily interrupted as different states. Do not collapse them into a single false value.

## Required adapter behavior

Both platforms must expose equivalent operations, using each platform's idiomatic async / coroutine APIs:

1. Discover or observe eligible devices through the official SDK.
2. Register / authorize the app using Meta's supported flow.
3. Connect and create a device session.
4. Read actual capabilities and permission states for the connected device.
5. Request a capability only after an explicit user action and the required explanation.
6. Start and stop camera, photo, speech, audio, display, input, and motion capabilities independently when supported.
7. Deliver events without blocking the UI thread / main actor.
8. Handle app backgrounding, device removal, low power, permission revocation, network changes, SDK errors, and interrupted streams.
9. Stop active media and release resources on explicit stop, teardown, or app lifecycle transitions required by Meta.
10. Preserve truthful state: never show LIVE, Connected, or Disconnected until the adapter confirms that state.

## Runtime capability negotiation

- Discover capabilities from the active DAT device/session and current SDK, not a hard-coded model-name lookup table.
- A local model profile may describe expected behavior for UI hints, but it must never override runtime capability results.
- Build UI from the intersection of: SDK support, active device support, granted permission, and current lifecycle availability.
- Re-evaluate capabilities after reconnect, firmware/app update, permission change, or device switch.
- Displayless devices must not expose display controls. Display devices may expose display controls only after DAT confirms support and the relevant permission/state is valid.
- Keep camera, speech, audio, display, inputs, and motion independently stoppable.

## Privacy and user control

- Camera, microphone, and transmission begin only after clear user intent and applicable permission.
- Show an unmistakable active indicator and a persistent stop control while media is active.
- Stop means stop data acquisition / frame delivery, not merely hide the preview.
- No covert recording, background capture, or automatic cloud transmission.
- Process locally first. Send only explicitly selected data to approved Hive services over authenticated encrypted transport.
- Keep credentials in platform-secure storage / approved secret configuration; never commit tokens, keys, serial numbers, or personal device data.
- Store only an opaque device identifier in routine logs. Any optional serial-number inventory field must be protected, access-limited, and excluded from logs and source control.
- Honor Meta's developer terms, acceptable-use policy, OS permission rules, and applicable privacy/recording laws.

## Cross-platform parity tests

For every supported capability, test the same user-visible behavior on iOS and Android:

- Supported and available
- Unsupported on this model
- Supported but permission denied
- Permission later granted
- Device removed during operation
- Stream interrupted and recovered
- App background / foreground transition
- Repeated start / stop
- Teardown failure and safe retry
- Device switch between a displayless and display-capable model
- SDK/device version mismatch
- No network / restored network (without assuming the local DAT link requires WAN)

A platform may have a temporary implementation gap, but the feature matrix must show it as a gap rather than implying parity.

## Non-goals

- No undocumented Bluetooth pairing or direct glasses transport.
- No direct-to-cloud camera stream by default.
- No requirement that every glasses model has every capability.
- No promise that Mock Device Kit simulates display glasses.
- No assumption that iOS remains an always-on background service.
- No production AI analysis until the user-authorized data path and backend security gates pass.
