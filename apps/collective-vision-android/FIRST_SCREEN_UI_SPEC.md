# Collective Vision — First-Screen UI and Interaction Specification

**Status:** Owner-approved behavior; Hive Pulse Compose screen foundation implemented on feature/collective-vision-android-foundation. Build and runtime behavior are not yet verified.
**App display name:** Collective Vision
**Product identity:** Powered by The Hive
**Proposed package ID:** com.collective.vision (not yet checked for availability or registered)

## 1. Purpose

Provide a clear, user-controlled path from disconnected, to an authorized device connection, to an explicitly started live camera preview. Device connection and camera activity must always be distinguished.

## 2. Approved controls

- **Open Eyes** — initiate the supported authorized connection flow. In this foundation, it reports that the Meta DAT adapter is not configured; it does not simulate connection.
- **Start Vision** — start preview only after a valid device connection and authorized session. Disabled until those confirmed prerequisites exist.
- **Pause Vision** — stop incoming preview frames while retaining the session where the SDK permits. Disabled until a real preview adapter exists.
- **Close Eyes** — stop preview, end session, and disconnect in safe order. Unavailable until the adapter can confirm lifecycle operations.
- **STOP VISION** — persistent, always-visible stop control; enabled only while the app has a confirmed preview-active state.

## 3. Initial screen

- Header: Collective Vision
- Subheader: Powered by The Hive
- Initial connection status: Disconnected
- Initial privacy status: Camera inactive — no preview running

## 4. State-aware behavior

| State | Visible status | Available action | Expected behavior |
|---|---|---|---|
| Disconnected | Disconnected; camera inactive | Open Eyes | Report adapter unavailable until DAT integration exists |
| Connected | Connected; camera inactive | Start Vision; Close Eyes | Start authorized session/preview or disconnect |
| Session active | Session active; camera inactive | Start Vision; Close Eyes | Start preview or end session and disconnect |
| Preview active | Live preview active | Pause Vision; Close Eyes; STOP VISION | Stop frame delivery or perform ordered teardown |
| Error | Safe error; camera state separate | Safe retry/cleanup only | Never imply recovery until confirmed |

Controls must follow actual SDK/session state, not optimistic button taps.

## 5. Privacy and safety

- No preview begins from app launch or device connection alone.
- No recording, photo capture, microphone/audio, cloud upload, AI analysis, or background capture in this foundation.
- Show a persistent truthful camera indicator while preview frames are received or rendered.
- Pause must stop preview frames, not merely hide the display.
- Close Eyes must stop preview, release camera resources, end session, then disconnect.
- If teardown fails, show error/cleanup-pending rather than claiming disconnection.
- Request only permissions required by implemented DAT functions and explain each before requesting.
- Provide accessible labels and adequate touch targets; do not rely on color alone.

## 6. Implementation boundary

The Compose screen and Gradle project are foundation work only. The Meta DAT adapter, real device callbacks, camera surface, permissions, build verification, and APK remain outstanding. Mock-device and physical-glasses tests must be reported separately.

## 7. Acceptance checks

- [ ] App opens Disconnected without camera activity.
- [ ] Open Eyes does not claim connection until the adapter confirms it.
- [ ] Start Vision is unavailable until connection/session prerequisites are confirmed.
- [ ] Preview-active state is visibly and accessibly indicated.
- [ ] Pause Vision stops frame delivery and leaves connection state truthful.
- [ ] Close Eyes performs safe ordered teardown.
- [ ] Stop Vision is always visible and only actionable for a confirmed active preview.
- [ ] Errors never display a false Connected, Preview active, or Disconnected state.
- [ ] No unapproved recording, audio, upload, or AI processing is present.
