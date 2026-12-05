# Collective Vision — Android source scaffold

**Scope:** This README documents the original glasses/DAT session-state scaffold. The independent phone-first inventory application is maintained in the separate draft [Android inventory PR](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/17), under `apps/collective-vision-android/`.
**Boundary:** The inventory app is a separate workstream; it does not imply that Meta glasses integration is implemented.

## Target and first milestone

- Initial hardware: Ray-Ban Meta Gen 2.
- Phone bridge: Android.
- First acceptance milestone: connect glasses and show the live camera preview in the Android app.
- Official integration source: Meta's CameraAccess sample, pinned for review to commit `73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4`.

## Meta Glasses Live Preview – Android App Concept

This diagram documents the intended first-milestone data path. It is an architecture concept, not evidence that the integration has been implemented or tested.

```mermaid
flowchart LR
    A["Ray-Ban Meta Gen 2"] -->|"Authorized camera stream via Meta DAT"| B["Collective Vision Android app"]
    B --> C["Live preview UI"]
    B --> D["Privacy and session controls"]
    D -->|"User can stop session"| B
    B -. "Later phase; not part of preview milestone" .-> E["Authenticated Collective API gateway"]
    E -.-> F["Approved AI services"]
```

**First-milestone boundary:** establish the authorized glasses-to-Android connection and render the live camera preview. Do not imply cloud upload, AI analysis, recording, or production deployment until each is separately implemented, permissioned, and verified. The Android app must make camera/session state visible and provide a clear stop control.

**Integration constraint:** use Meta's Wearables Device Access Toolkit (DAT) as the supported access path. Do not assume the glasses expose a direct camera stream to arbitrary third-party apps.

## First-screen interaction

The owner approved the initial app identity and button labels:

- App display name: **Collective Vision**
- Product identity: **Powered by The Hive**
- Primary connection action: **Open Eyes**
- Preview action: **Start Vision**
- Pause action: **Pause Vision**
- Session shutdown/disconnect action: **Close Eyes**

These labels are documented in [the first-screen UI specification](FIRST_SCREEN_UI_SPEC.md). The specification defines state-aware behavior and privacy requirements; it is not an implemented glasses UI.

## Official source to integrate

- Sample overview and setup: https://github.com/meta/meta-wearables-dat-android/tree/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess
- Main activity: https://github.com/meta/meta-wearables-dat-android/blob/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess/app/src/main/java/com/meta/wearable/dat/externalsampleapps/cameraaccess/MainActivity.kt
- Camera lifecycle implementation: https://github.com/meta/meta-wearables-dat-android/blob/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess/app/src/main/java/com/meta/wearable/dat/externalsampleapps/cameraaccess/camera/CameraViewModel.kt
- Wearables registration/device management: https://github.com/meta/meta-wearables-dat-android/blob/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess/app/src/main/java/com/meta/wearable/dat/externalsampleapps/cameraaccess/wearables/WearablesViewModel.kt

Meta's sample is the authoritative implementation reference for DAT calls. The Kotlin file in this directory is original Collective session-state foundation code; it does not pretend to implement Meta's SDK or camera streaming.

## Developer setup

1. An authorized person registers the application in the Meta Wearables Developer Center: https://developers.meta.com/wearables/
2. Review the DAT guide: https://developers.meta.com/wearables/device-access-toolkit/
3. Follow the current official sample prerequisites and build instructions.
4. Store `mwdat_application_id` and `mwdat_client_token` only in local developer configuration (for example, ignored `local.properties`) or approved secret storage. Never commit credentials.
5. Enable Developer Mode in the Meta AI app and follow Meta's supported registration/pairing flow.

## Planned source layout

- `app/src/main/java/com/collective/vision/session/` — provider-neutral session state and transitions.
- `app/src/main/java/com/collective/vision/device/meta/` — Meta DAT adapter, to be implemented from the pinned official sample.
- `app/src/main/java/com/collective/vision/camera/` — preview and capture UI.
- `app/src/main/java/com/collective/vision/privacy/` — consent, visible camera/transmission state, and stop controls.
- `app/src/main/java/com/collective/vision/network/` — later authenticated API gateway client.
- `app/src/test/` — state-transition tests.

## Glasses integration status

- No Meta DAT calls are implemented in the Collective source scaffold.
- No physical glasses have been paired or tested.
- No live preview, upload, or AI request has been demonstrated.

See [the full MVP specification](../../docs/collective_vision_android_mvp.md), [the hardware handoff note](../../docs/collective_vision_hardware_handoff.md), and [the phone-side APK work plan](PHONE_SIDE_APK_WORK_PLAN.md).

## Android inventory workstream

The independent Android inventory app in PR #17 currently includes:
- Product list, search, add/edit, low-stock thresholds, and product barcodes.
- Set on-hand, receive, and deduct with review and explicit confirmation.
- App-private JSON persistence and stock movement history.
- User-initiated Google Play services barcode scanning.
- Vendor delivery planning with HTTPS tracking/vendor links.
- Token-free Square catalog import preview models; live OAuth/API connection is not enabled.

**Build status:** GitHub Actions run [47476119583](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47476119583) passed Android unit tests, assembled the debug APK, and uploaded the artifact. Device installation, scanner behavior, and persistence across process restart still need physical-device verification. The artifact is a debug build, not a production-signed release. See [the detailed inventory status](INVENTORY_IMPLEMENTATION_STATUS.md).
