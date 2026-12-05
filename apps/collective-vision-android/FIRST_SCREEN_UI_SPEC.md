# Collective Vision — First-Screen UI and Interaction Specification

**Status:** Owner-approved behavior; Compose screen and Meta Wearables DAT registration/session/camera-stream integration are implemented on the feature branch. The committed Gradle 8.13 wrapper and wrapper-based CI are verified: workflow run #40 passed on current PR head `467367eb82c510f10c3a46ac2f933eeeec332131`. Device/runtime verification remains pending.
**App display name:** Collective Vision
**Product identity:** Powered by The Hive
**Android application ID:** `com.collective.vision` (configured in Gradle; Meta Developer Center registration match still requires confirmation)

## Visual identity — Hive Mind command interface

The Android experience uses a unified Hive Mind visual language across the main screen, launcher icon, and Android system chrome:

- Near-black graphite foundation with low-contrast honeycomb geometry.
- Amber/gold hexagonal Hive core as the primary brand mark.
- Compact network telemetry for glasses count, session state, and camera state.
- Dedicated Vision Feed panel with explicit LIVE/STANDBY state.
- High-contrast Open Eyes and Start Vision actions, with STOP VISION fixed outside the scrolling content and always visible.
- Clear privacy statement; visual styling must never imply that the camera is active unless the DAT stream state confirms it.

## 1. Purpose of the first screen

Provide a clear, user-controlled path from disconnected, to an authorized device connection, to an explicitly started live camera preview. The screen must always distinguish device connection from camera activity.

## 2. Approved primary labels

- **Open Eyes** — initiate the supported, authorized glasses connection flow. This does not start camera preview.
- **Start Vision** — start the live camera preview only after a valid device connection and active authorized session.
- **Pause Vision** — stop incoming preview frames while retaining the device connection/session where the SDK permits. The UI must report the actual resulting state.
- **Close Eyes** — stop preview if active, end the session, and disconnect using safe ordered teardown. Do not show Disconnected until the adapter confirms teardown/disconnection.
- **STOP VISION** — persistent, always-visible stop control; enabled only while preview is confirmed active.

These labels were accepted by the owner in the December 1, 2026 conversation.

## 3. Initial screen copy

**Header:** Collective Vision

**Subheader:** Powered by The Hive

**Connection status (initial):** Disconnected

**Privacy status (initial):** Camera inactive — no preview running

**Primary action:** Open Eyes

**Secondary actions (enabled only when their prerequisites are met):** Start Vision, Pause Vision, Close Eyes

## 4. State-aware control behavior

| App state | Visible status | Available action | Expected behavior |
|---|---|---|---|
| Disconnected | Disconnected; camera inactive | Open Eyes | Begin authorized device connection flow |
| Connected | Connected; camera inactive | Start Vision; Close Eyes | Start an authorized session/preview sequence, or disconnect |
| Session active, preview stopped | Connected; session active; camera preview inactive | Start Vision; Close Eyes | Start preview, or end session and disconnect |
| Preview active | Connected; live preview active | Pause Vision; Close Eyes | Stop frame delivery, or stop preview and close session |
| Error | Error with safe explanation; camera state shown separately | Retry only when safe; Close Eyes if cleanup is pending/available | Do not imply recovery until confirmed |

Exact enabled/disabled controls must follow the real SDK/session state, not optimistic button taps.

## 5. Privacy and safety requirements

- No camera preview begins from app launch or device connection alone.
- No recording, photo capture, microphone/audio, cloud upload, AI analysis, or background capture is included in this first-screen milestone.
- Show a persistent, truthful camera indicator while preview frames are being received or rendered.
- Pause Vision must stop preview frames; it must not merely hide the preview while capture continues.
- Close Eyes must request ordered teardown: stop preview, release camera resources, end session, then disconnect.
- If teardown fails or is incomplete, show an error/cleanup-pending state rather than claiming the device is disconnected.
- Request only permissions required by implemented DAT functions; explain each permission before requesting it.
- Provide accessible labels and adequate touch targets; do not rely on color alone for connection or camera state.

## 6. Error and recovery copy

Use plain, non-sensitive messages, for example:
- “Couldn’t connect. Check device availability and try again.”
- “Camera preview couldn’t start. Your device remains connected.” (only if connection is actually retained)
- “Closing session…” while teardown is in progress.
- “Couldn’t safely close the session. Try again.”

Do not expose tokens, internal stack traces, personal data, or raw SDK diagnostics in user-facing messages.

## 7. Implementation boundary and handoff

The Gradle project, Compose screen, Meta DAT 1.1.0 registration/session/camera flow, decoded YUV preview path, and checksum-pinned Gradle 8.13 wrapper are present on the feature branch. Workflow run #44 passed on commit `bb0946d25ec9ca1bef7b6598b4706cc26e8b61de` and uploaded a debug APK. Later commits require their own successful workflow. MockDevice and physical-glasses validation remain outstanding. Preview conversion assumes planar YUV 4:2:0 and must be checked against real frames.

## 8. Acceptance checks for the first screen

- [ ] App opens in Disconnected state without starting camera activity.
- [ ] Open Eyes starts only the authorized connection flow.
- [ ] Start Vision is unavailable until connection/session prerequisites are confirmed.
- [ ] Preview-active state is visibly and accessibly indicated.
- [ ] Pause Vision stops frame delivery and leaves connection state truthful.
- [ ] Close Eyes performs safe ordered teardown.
- [ ] STOP VISION is always visible and only actionable for a confirmed active preview.
- [ ] Errors never display a false Connected, Preview active, or Disconnected state.
- [ ] No unapproved recording, audio, upload, or AI processing is present.
