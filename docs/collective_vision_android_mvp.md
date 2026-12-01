# Collective Vision — Android MVP Build Specification

**Project:** The Collective / Collective SI  
**Owner / final authority:** James Robert Berry  
**Initial hardware target:** Ray-Ban Meta Gen 2  
**Host device:** Android phone (Motorola, Android 16 reported by owner)  
**Status:** Build specification committed; application code, SDK registration, and device tests are not yet complete.  
**Priority:** Fastest verifiable path to a working camera-to-Android prototype.

## 1. Objective

Build an Android application named **Collective Vision** that connects to supported Meta AI glasses through Meta's Wearables Device Access Toolkit (DAT), receives a live camera stream on the phone, and later routes approved visual context to The Collective's AI services.

The first milestone is **glasses → Android live camera preview**. Do not begin with multi-agent orchestration, continuous cloud streaming, or workplace automation until this link is proven.

## 2. Verified platform facts (checked November 29, 2026)

- Meta's official Wearables FAQ lists Ray-Ban Meta Gen 1 and Gen 2 as supported DAT devices. Device capabilities can vary by model.
- Meta describes DAT as an Android/iOS mobile-app integration providing video streaming, photo capture, microphone/audio, motion, and related capabilities.
- Meta's official Android repository provides a CameraAccess sample that connects to glasses, starts a device session, starts a live preview, captures photos, records video, and stops the session.
- The sample's documented setup uses Android Studio, JDK 17+, Android SDK 36+, Meta developer application credentials, and Developer Mode enabled in the Meta AI app.
- Meta's FAQ says DAT 1.0 is a stable supported release rolling out from September 30, 2026. The Android GitHub README and SDK repository content may carry older preview wording; verify the selected artifact/version and current documentation before implementation.
- The current Android repository README identifies SDK version 1.1.0 and Maven Central artifacts under `com.meta.wearable`.
- Meta's Android repository lists synchronized PCM audio received through the camera stream as experimental and unavailable for production publishing. Do not make production audio-streaming depend on that capability. Evaluate supported speech recognition / audio APIs separately.
- Meta provides MockDeviceKit to simulate glasses pairing, device state, permissions, and camera media before physical hardware is available.

Primary references:
- Meta Wearables FAQ: https://developers.meta.com/wearables/faq/
- Meta DAT overview: https://developers.meta.com/wearables/device-access-toolkit/
- Official Android SDK repository: https://github.com/meta/meta-wearables-dat-android
- Official CameraAccess sample: https://github.com/meta/meta-wearables-dat-android/tree/main/samples/CameraAccess
- CameraAccess README: https://github.com/meta/meta-wearables-dat-android/blob/main/samples/CameraAccess/README.md
- Android getting-started skill: https://github.com/meta/meta-wearables-dat-android/blob/main/plugins/mwdat-android/skills/getting-started/SKILL.md

## 3. MVP scope and acceptance criteria

### Milestone 0 — Developer readiness
- Create/confirm the Collective developer organization and DAT application in Meta's developer portal.
- Confirm Ray-Ban Meta Gen 2 is available in the target region/account and that the Meta AI app can pair and update it.
- Confirm Android Studio, JDK, Android SDK, Gradle, and Kotlin versions against the current official CameraAccess sample.
- Store application ID/client token in local developer configuration or approved secret storage; never commit credentials.

**Acceptance:** Developer application exists, credentials are configured locally, and the project builds without exposing secrets.

### Milestone 1 — Android app shell and simulated glasses
- Create a native Kotlin Android project named Collective Vision.
- Add only required DAT modules initially: core, camera, and mock-device/testing dependencies as appropriate to the current SDK.
- Implement a simple status screen: Not connected / Connected / Session active / Camera preview active / Error.
- Add explicit Connect, Start Session, Start Preview, Capture Photo, Stop Preview, End Session, and Disconnect controls.
- Integrate MockDeviceKit and test permission denial, device unavailable, power/wear state, stream start/stop, and camera frame delivery.

**Acceptance:** App builds and runs on an Android test device/emulator supported by the sample; simulated camera frames appear; lifecycle and error states are handled; stop/disconnect reliably releases the session.

### Milestone 2 — Physical Ray-Ban Meta Gen 2 connection
- Install/update Meta AI app and pair the glasses through Meta's supported process.
- Enable Developer Mode in the Meta AI app.
- Register the Collective Vision app as required by DAT and grant only necessary permissions.
- Connect, start session, attach camera, and render the live preview.
- Test repeated connect/disconnect, phone screen lock/background behavior, glasses power/hinge/wear states, Bluetooth/Wi-Fi transitions, and recovery after interruption.

**Acceptance:** Physical Gen 2 glasses deliver a live preview to the Android app across repeated test cycles. Record device/firmware/app/SDK versions and reproducible test results.

### Milestone 3 — Controlled visual data pipeline
- Process frames locally first. Provide user-controlled capture, pause, stop, and transmission status.
- Add a backend API gateway only after local preview is stable.
- Send selected frames or short user-authorized clips over authenticated TLS connections; do not assume the glasses provide a direct cloud feed.
- Add upload size/rate limits, retries, queueing, timeouts, cancellation, and explicit deletion/retention behavior.
- Return AI analysis to the phone; add audio readout only after a supported output path is validated.

**Acceptance:** A user-authorized test image reaches a controlled backend, is analyzed, and a response returns to the app with traceable request ID, timestamps, and error handling. Continuous streaming is a separate opt-in experiment, not an assumed default.

### Milestone 4 — Collective AI integration
- Route requests through a controlled Collective service, not directly from the glasses to individual AI vendors.
- Enforce the existing AI role registry and least-privilege access.
- Label AI output as advisory; human owner/operator retains authority over consequential actions.
- Keep model credentials server-side; do not embed provider secrets in the Android app.
- Add audit records for user command, data shared, service/model called, result, and approval/action state.

**Acceptance:** One approved visual question can be routed to one configured AI provider and returned to the phone. Multi-agent routing remains disabled until single-provider behavior and access controls pass tests.

## 4. Proposed app architecture

```
Ray-Ban Meta Gen 2
  |  Meta DAT device session / camera stream
  v
Collective Vision (Android / Kotlin)
  |-- DAT connection + session lifecycle
  |-- Camera frame preview and local capture
  |-- Permission / consent / privacy controls
  |-- Speech and audio adapter (separate capability)
  |-- Upload queue and network-state handling
  v
Collective API Gateway (future backend)
  |-- Authentication and authorization
  |-- Input validation, rate limits, retention controls
  |-- Request/audit IDs
  v
Approved AI provider adapter(s)
  v
Response to Android app -> supported glasses audio/output path
```

Suggested package boundaries:
- `device/meta`: DAT adapter, registration, session, camera lifecycle.
- `camera`: frame preview, capture, local processing.
- `permissions`: runtime permissions and user consent state.
- `network`: authenticated API client, retries, upload cancellation.
- `ai`: provider-neutral request/response models.
- `audit`: event records with minimized sensitive content.
- `ui`: connection, camera, transmission, and settings screens.

## 5. Security, privacy, legal, and operational controls

- Camera and microphone are off until an explicit user action or clearly disclosed approved workflow starts them.
- Show an unmistakable in-app recording/transmission state; provide immediate stop.
- Do not covertly record workers, customers, bystanders, private areas, payment-card data, or confidential business information.
- Before any workplace pilot, obtain legal review of applicable federal/state recording, privacy, employment, notice, consent, biometric, and data-retention requirements. Obtain site/operator authorization and required worker/customer notices.
- Use least privilege, encrypted transport, server-side secrets, short retention by default, access logs, deletion controls, and incident response.
- Never use camera analysis as the sole basis for safety-critical decisions, discipline, inventory valuation, food-safety compliance, or financial reporting.
- Do not claim offline AI capability unless a specific local model and offline workflow have been implemented and tested. Offline mode initially means graceful pause/queue and clear status, not guaranteed inference.
- The app must not bypass Meta pairing, permission, or device security mechanisms.

## 6. Known blockers / dependencies

1. Meta developer organization and DAT app registration/credentials must be completed by an authorized human.
2. The physical Ray-Ban Meta Gen 2 glasses and compatible Meta AI app/firmware are needed for end-to-end hardware verification; MockDeviceKit can be used before then.
3. Confirm the exact supported Android version and device compatibility against the current Meta AI app and SDK requirements.
4. Production-ready glasses microphone streaming must not be assumed; the repository documents PCM camera-stream audio as experimental and unavailable for production publishing.
5. The Collective API gateway and approved AI-provider credentials are not yet established by this specification.

## 7. Immediate next actions (in order)

1. Set up the Android project from Meta's official CameraAccess sample rather than inventing a new device integration.
2. Pin the current compatible DAT SDK version after checking the official changelog and sample; do not blindly copy stale version numbers.
3. Build and run the sample with MockDeviceKit.
4. Implement the Collective Vision app shell and connection/camera lifecycle.
5. Verify the app on the Motorola Android 16 phone, subject to SDK and Meta AI app compatibility.
6. Complete physical Gen 2 connection testing.
7. Only then add controlled backend transmission and AI analysis.

## 8. Verification rule

Every milestone must be marked **Proposed**, **In progress**, **Verified**, **Blocked**, or **Completed with evidence**. A design document, successful repository commit, or simulated preview is not proof of physical-glasses connectivity. Record test device, OS, glasses model/firmware, Meta AI app version, DAT SDK version, test steps, expected result, actual result, and evidence. Never claim 100% error-free operation; report measured test coverage and known limitations.


## 9. Acquisition handoff and source scaffold update (November 29, 2026)

The exact message and official links intended for the person sourcing the glasses are recorded in [Collective Vision Hardware Handoff](collective_vision_hardware_handoff.md). The Android source scaffold is located in `apps/collective-vision-android/`.

The first Kotlin file, `app/src/main/java/com/collective/vision/session/VisionSessionState.kt`, defines provider-neutral connection/session/preview states and guarded lifecycle transitions. It is foundation code only: it does not invoke Meta DAT, render a camera preview, or establish a connection.

The official Meta CameraAccess sample was reviewed at commit `73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4`. Integrate its current SDK patterns rather than inventing Meta API calls. The app scaffold currently has no Gradle project files and has not been built.


## 10. Offline connectivity and recovery synchronization

The offline-first design is specified separately in [Collective Vision Offline Connectivity and Sync](collective_vision_offline_connectivity_and_sync.md). The app must use supported Meta DAT device sessions and must not assume that Bluetooth, Wi-Fi, a phone hotspot, or a local gateway can carry every capability on every model.

Key requirements:
- Use Wi-Fi/cellular for remote Hive services when available; use a supported local network for nearby nodes when WAN is unavailable.
- Use Bluetooth only for capabilities and data rates supported by the selected DAT SDK and hardware.
- Queue approved local events in encrypted phone/gateway storage; do not assume glasses-side persistent recording.
- Synchronize with unique IDs, integrity checks, acknowledgements, bounded retries, idempotent processing, and conflict handling.
- Clearly distinguish offline, connected, syncing, synchronized, and failed states.
- Verify WAN-off session and camera behavior on the physical target before promising offline glasses operation.

**Status:** Architecture documented; implementation and hardware validation remain open.


## 11. Contributor coordination — Robbie application work (November 30, 2026)

- **Acknowledgment:** Robbie's planned contribution to the Collective Vision application work is recognized and welcomed.
- **Our assigned workstream:** Continue the Android implementation path in this repository, using Kotlin and Meta's official Wearables Device Access Toolkit / CameraAccess sample. The Android MVP's first acceptance target remains a verified glasses-to-Android live camera preview.
- **Robbie's workstream:** Robbie is expected to work on an Android or iPhone application version. The precise platform allocation and whether this is a parallel implementation, an iOS counterpart, or a shared/cross-platform contribution must be confirmed with Robbie before assigning overlapping code ownership.
- **Coordination boundary:** Do not overwrite, merge, or treat unreviewed external work as adopted. Exchange implementation details through documented proposals or pull requests; cross-check SDK/API claims, security/privacy controls, build results, and compatibility before integration.
- **Governance:** James Robert Berry retains final authority over scope changes, architecture decisions, repository merges, credentials, spending, and deployment. This acknowledgment does not imply that Robbie's implementation has been received, reviewed, or merged.
- **Status:** Robbie's participation is acknowledged as planned; platform split, deliverables, branch/repository location, and schedule remain to be confirmed. Our Android workstream remains active.
