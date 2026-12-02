# Collective Vision — Offline Connectivity, Local Operation, and Recovery Sync

**Project:** The Collective / Collective SI  
**Equal project co-final authorities:** James Robert Berry and Robbie  
**Future Endeavors LLC owner/operator:** James Robert Berry  
**Status:** Proposed architecture; no offline behavior or transport fallback has been implemented or tested.  
**Date:** November 30, 2026  
**Related:** [Android MVP specification](collective_vision_android_mvp.md), [Hive Brain architecture](hive_brain_honeycomb_architecture.md), [Legal compliance and authority sign-off](legal_compliance_and_authority_signoff.md).

## 1. Objective

Collective Vision should remain useful during internet outages without pretending that cloud AI, remote services, or every glasses capability remains available. The system should preserve approved local work, show its connectivity state, and synchronize queued records with the Hive Brain after a trusted connection returns.

**Design principle:** Internet connectivity is preferred for remote services, but it must not be a prerequisite for safe local capture, local status, approved local workflows, or durable queuing where the hardware and SDK permit them.

"Always connected" is an availability goal, not a guarantee. The app must clearly show when it is disconnected, when data is queued, and when synchronization is complete.

## 2. Connection model

Use a transport-adapter design rather than hard-coding one network path:

1. **Glasses-to-phone device link:** Use Meta's supported Wearables Device Access Toolkit (DAT) and official device session. The SDK owns the supported glasses pairing/session behavior. Do not bypass Meta pairing, authorization, or device controls.
2. **Phone-to-Hive primary path:** Wi-Fi or cellular internet for authenticated communication with the remote Collective gateway and cloud services.
3. **Phone-to-local-node path:** When WAN internet is unavailable, use a supported local Wi-Fi network/hotspot or local gateway for nearby nodes. A local network may continue to operate without an internet uplink.
4. **Bluetooth fallback/control path:** Use Bluetooth only for functions and payload sizes supported by the device, operating system, and DAT. It can support device connectivity and low-volume control/status; it must not be assumed to replace every Wi-Fi or internet capability.
5. **Optional local gateway:** A powered, secured phone, tablet, or dedicated edge device may host a local message broker, encrypted queue, and approved local services. It must have its own identity, access controls, storage limits, backup/recovery plan, and health status.

The application should select among supported paths based on availability, capability, security, power, and data cost. Do not claim that a user-configured hotspot or gateway can carry Meta camera traffic unless that exact configuration is supported and tested.

## 3. Meta DAT facts and limitations to verify

Meta's official Wearables FAQ states DAT supports Android and iOS and lists Ray-Ban Meta Gen 1 and Gen 2 among supported devices; capabilities vary by model. The official Android DAT camera-streaming guide documents camera streaming and notes that lower resolution and frame rate usually produce better visual quality per frame over Bluetooth. The official Android setup guide includes Bluetooth and Internet permissions and documents registration/session setup. The public documentation reviewed does **not** establish a guarantee that all DAT functions, registration, or camera streaming continue during a complete internet outage.

Therefore:
- Keep DAT as the supported glasses adapter.
- Do not assume the glasses connect directly to arbitrary third-party applications; the intended integration path is the authorized Collective mobile app using DAT.
- Test Bluetooth camera-stream behavior on the actual target glasses/phone and selected SDK version.
- Test whether a previously registered app can start/recover a local device session with WAN disabled.
- Treat registration, first-time authorization, firmware updates, app updates, and cloud-dependent services as potentially requiring internet.
- Do not promise uninterrupted camera streaming or offline AI until tested on target hardware.

Official references reviewed November 30, 2026:
- Meta Wearables FAQ: https://developers.meta.com/wearables/faq/
- Meta Android DAT camera-streaming guide: https://github.com/meta/meta-wearables-dat-android/blob/main/plugins/mwdat-android/skills/camera-streaming/SKILL.md
- Meta Android DAT getting-started guide: https://github.com/meta/meta-wearables-dat-android/blob/main/plugins/mwdat-android/skills/getting-started/SKILL.md
- Meta Device Access Toolkit: https://developers.meta.com/wearables/device-access-toolkit/

## 4. Offline operating modes

| Mode | Available behavior | Unavailable / restricted behavior |
|---|---|---|
| Online | Glasses link, remote Brain services, authorized AI providers, sync | Normal policy limits still apply |
| Internet unavailable, local link active | Local app, approved on-device functions, encrypted queue, nearby local nodes if reachable | Cloud AI, remote dashboards, external APIs, remote notifications |
| Bluetooth-only | Supported glasses connection and limited local control/media according to DAT and device capability | Do not assume full-rate video, large transfers, or every app feature |
| Local Wi-Fi with no WAN | Local gateway, local services, local message exchange, store-and-forward | Internet-dependent services and cloud models |
| Glasses disconnected, phone online | Phone app, cached approved context, remote services where appropriate | Live glasses camera/audio input |
| Phone/gateway unavailable | No guarantee of capture, relay, or synchronization | Do not claim the glasses alone preserve all app data unless a supported glasses-side recording/storage API is verified |

Offline AI is a separate capability. It requires a locally installed model, sufficient device resources, approved model licensing, and tested privacy/safety boundaries. Without that, offline mode means safe local operation and queued synchronization, not cloud-equivalent intelligence.

## 5. Store-and-forward memory and synchronization

The durable queue should live on the phone or approved local gateway, not be assumed to exist inside the glasses.

For each approved event or captured item, record only what is needed:
- unique event ID and device/node ID;
- capture time and local sequence number;
- event type and user/purpose authorization reference;
- payload reference or encrypted payload;
- content hash/integrity metadata;
- sensitivity label and retention/deletion deadline;
- synchronization state: queued, sending, acknowledged, conflict, rejected, expired, or deleted.

Synchronization workflow:
1. Detect WAN loss and show **Offline — local operation only**.
2. Continue only approved local functions.
3. Save approved records to encrypted local storage with bounded capacity and retention.
4. Preserve event order and unique IDs; do not overwrite older queued records silently.
5. When connectivity returns, re-authenticate the node and validate current permissions and policy version.
6. Upload in resumable batches over authenticated encrypted transport.
7. Require server acknowledgements; retry with bounded backoff.
8. Make processing idempotent so retries do not duplicate actions or records.
9. Detect conflicts and stale data; use explicit reconciliation or human review rather than silently overwriting authoritative records.
10. Mark an item synchronized only after the server confirms durable receipt. Retain or delete the local copy according to the approved retention policy.
11. Record sync result and failures in an audit log.

A successful network reconnection does not itself prove that queued data was uploaded or processed. The UI must distinguish connected, syncing, synchronized, and sync failed.

## 6. Memory, privacy, and security rules

- No covert recording or background capture. Capture and transmission require clear user controls, appropriate notices, and legally required consent.
- Default to event-based capture or explicitly initiated short clips, not continuous recording.
- Show a visible capture/transmission state and a readily available stop control.
- Encrypt local queued data at rest using platform-backed key storage where available; protect transport with modern authenticated encryption.
- Keep credentials and model-provider secrets out of the glasses and mobile client.
- Enforce least privilege, access logging, retention limits, deletion requests, and remote revocation.
- Apply storage quotas and a documented full-storage policy. Never silently discard protected or unsynchronized records; pause capture and notify the user when the safe limit is reached.
- Do not store more sensitive content than the approved purpose requires. Prefer metadata or derived summaries over raw video when sufficient.
- Do not treat AI-generated summaries as a substitute for original evidence or official records.
- On a suspected compromise, follow Operation Black Out and preserve evidence; do not automatically destroy queued records.

## 7. Local gateway requirements

A local gateway is optional, not a magic internet replacement. If selected, it must:
- operate on a supported local network independent of WAN;
- authenticate every node and enforce per-node permissions;
- provide encrypted local transport and encrypted durable storage;
- expose health, power, storage, and last-sync status;
- queue and reconcile messages without duplicate execution;
- isolate itself safely if compromised;
- support controlled software updates, backup, restore, and key rotation;
- never bypass Meta or phone operating-system permissions.

A phone hotspot may be a useful first experiment. A dedicated gateway should be considered only if tests show the phone cannot meet reliability, storage, power, or multi-device requirements.

## 8. Test plan and acceptance criteria

Run tests on the actual target Android phone, supported glasses, firmware, Meta AI app, and pinned DAT SDK version. Record exact versions and evidence.

1. Complete normal pairing and app registration while online.
2. Start a glasses session and verify camera stream with internet enabled.
3. Disable WAN while leaving the glasses-to-phone link active; observe whether the DAT session and camera stream continue.
4. Capture an explicitly authorized test event while offline; verify encrypted local persistence and queue metadata.
5. Restart the app and phone; verify queued data survives according to the design.
6. Restore internet; verify re-authentication, resumable upload, acknowledgements, and correct sync state.
7. Interrupt upload midway; verify bounded retry and no duplicate processing.
8. Test Bluetooth loss, Wi-Fi loss, hotspot loss, gateway power loss, full storage, clock drift, stale policy, revoked permissions, and conflicting events.
9. Verify deletion/retention behavior and that stop controls halt capture and transmission.
10. Repeat tests and document failures; do not mark offline support verified based on one successful run.

**Acceptance:** Offline mode is verified only for the specific functions, hardware, software versions, and outage conditions that pass these tests. No blanket "works without internet" claim is allowed.

## 9. Implementation order

1. Keep the first milestone focused on a working glasses-to-Android session and camera preview.
2. Add a transport and connectivity monitor to the Android app.
3. Add encrypted local event storage and a bounded upload queue.
4. Verify reconnect, acknowledgements, retries, and idempotency with simulated events.
5. Test WAN-off behavior with physical glasses and the selected DAT SDK.
6. Add local Wi-Fi gateway support only after the simpler phone-based architecture is measured.
7. Add optional local AI only after hardware capacity, model license, privacy, and quality are reviewed.
8. Require approval from either project co-authority and any applicable legal/security review before a field pilot or production deployment. Separate company signatory authority and external approvals remain required where applicable.

**Current status:** Design only. No Bluetooth fallback, offline capture queue, local gateway, local AI, or automatic synchronization has been implemented or hardware-tested.
