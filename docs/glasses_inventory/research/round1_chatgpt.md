# Round 1 — ChatGPT — Independent Collective Vision Review

**Date checked:** November 30, 2026  
**Project:** The Collective / Collective Vision  
**Target:** Ray-Ban Meta Gen 2 + Android  
**Status:** Independent research and engineering proposal. No app build, hardware test, legal clearance, or commercial pilot is claimed.

---

## Summary

- **The first milestone is feasible in principle:** Meta's official documentation describes DAT 1.0 as a stable release and explicitly lists Ray-Ban Meta Gen 1 and Gen 2 as supported. Meta provides an Android CameraAccess sample and MockDeviceKit for development before physical hardware testing.
- **The repository is not yet an Android application that can be built:** the current Collective Vision directory has a README and a small Kotlin session-state scaffold, but its own README says Gradle project files and DAT calls have not been added. The immediate engineering task is to adapt the official sample, not write a speculative SDK wrapper.
- **Use a staged, human-confirmed inventory workflow:** start with live preview and user-triggered still-image capture. Do not promise automatic stock counts or run continuous AI analysis until a labeled test set demonstrates acceptable accuracy.
- **The Gen 2 is a reasonable first development target, not yet a proven commercial device:** it is listed as supported by DAT, but the shop use case still depends on image quality, battery runtime, connectivity in freezers, developer access, and commercial terms.
- **Robbie's merge of PR #3 advanced the research process:** Claude's report is now on main, but its claims and recommendation remain proposals pending independent cross-check and owner decisions.

## Recommendation

Proceed with a narrow Android proof of connection using Meta's current CameraAccess sample and MockDeviceKit. Keep the purchased Gen 2 for the first test cycle unless delivery, compatibility, or return-window facts change. Do not buy additional hardware or commit to a customer pilot yet.

The first demonstrable outcome should be:

1. Collective Vision launches on the Android phone.
2. The user explicitly connects to glasses and starts a session.
3. The app displays a live camera preview.
4. The user can capture a still image and stop the session.
5. The app reliably returns to a disconnected state after stop, disconnect, or interruption.

Only after this works should the team test inventory recognition. Begin with labeled cartons and barcodes, then loose produce boxes, and only then ice-cream tubs or fill-level estimation. Every proposed count should show confidence and require human confirmation before it changes inventory records.

## 1. Feasibility on Ray-Ban Meta Gen 2

### Platform support

Meta's current Wearables FAQ states that DAT 1.0 is a stable supported release (rollout began September 30, 2026) and lists Ray-Ban Meta Gen 1 and Gen 2 among supported devices. Meta describes the toolkit as a mobile-app integration for camera/video streaming, photo capture, microphone and audio, and other capabilities. The FAQ also says capability availability varies by device.

Meta's official Android CameraAccess sample documents the operational lifecycle: connect/register, start a device session, start preview, capture photos or record video, stop preview, end session, and disconnect. The current sample README lists Android Studio Narwhal (2025.1.1)+, JDK 17+, and Android SDK 36+ as prerequisites. It accepts credentials from local.properties and supports testing without glasses being mandatory for initial development.

The current Android getting-started skill lists DAT SDK 1.1.0 and Maven Central artifacts under `com.meta.wearable`. The Android repository's top-level README still contains older developer-preview wording. Treat that README text as stale where it conflicts with Meta's current FAQ and current getting-started material; pin and record the exact SDK/sample revision used by the project.

**Gen 2 display limitation:** Gen 2 is a displayless device. The first user interface must be on the Android phone, with audio feedback only where a supported audio output path is implemented and tested. Do not design the first milestone around visual overlays in the lens.

### What is not established yet

- The exact photo resolution returned by the chosen capture API under the selected SDK and device firmware must be measured.
- Real-world battery runtime during repeated or continuous camera use must be measured on the purchased glasses.
- Connectivity and upload behavior inside the actual shop's freezer/storage areas must be tested.
- Camera performance for stock counts, obscured items, stacked boxes, and fill-level estimates has not been validated.
- The owner's developer organization/app registration, credentials, physical pairing, and hardware delivery/firmware state must be confirmed before claiming end-to-end readiness.

### Inventory accuracy

Do not publish an accuracy percentage before testing. Use a small ground-truth dataset with item labels, known quantities, different shelf positions, lighting, occlusion, packaging, and repeat passes. Report precision, recall, count error, and the percentage of cases requiring manual correction separately.

Expected difficulty by task (engineering judgment, not measured result):

| Task | Relative difficulty | First method |
|---|---|---|
| Read a clearly visible product label or barcode | Lower | Still image + barcode/text recognition |
| Count visible labeled cases | Moderate | Shelf-by-shelf still images + human confirmation |
| Count loose or partially occluded produce boxes | High | Multiple angles + manual correction |
| Estimate ice-cream tub fill level | Very high | Do not make this an MVP acceptance criterion |

The system should store a count only after worker confirmation. It should distinguish "not visible" from "zero on hand" and "unable to identify" from a confident item match.

## 2. Competition and market position

NomadGo publicly describes smartphone/tablet-based computer-vision inventory workflows for restaurants and retail. This is a real adjacent competitor and a useful benchmark for scan flow, user confirmation, and POS/inventory integration. Claude's round-one research also identifies Augmodo's wearable Smartbadge and Marble's restaurant back-office AI as adjacent offerings; those claims should be independently verified before use in a business case.

I did not establish, from the sources reviewed for this report, that no competitor has a Meta-glasses inventory product. Treat "no direct Meta-glasses competitor" as **unverified**, not as a market fact.

A defensible initial differentiator would be a low-friction, hands-free capture workflow for a small independent shop, integrated with its existing inventory process. This is a hypothesis to test with the shop operator, not a validated market advantage.

## 3. Need, pricing, and unit economics

The first validation should be operational rather than a broad market-size exercise:

- Time the shop's current inventory process by area and item class.
- Record how many staff members participate and how often counts are repeated.
- Compare the manual count with a blinded, confirmed image-assisted count.
- Measure missed items, false detections, corrections, and total time.
- Identify the current POS/inventory system and whether it exposes usable APIs or exports.
- Ask the operator what measurable monthly savings would justify paying for the tool.

Do not set a subscription price from competitor list prices alone. Calculate the cost of glasses, phone compatibility, cloud inference, storage, support, integration, and ongoing model evaluation. A pilot price should not be proposed until the workflow demonstrates repeatable value.

## 4. Reasons not to proceed / risk register

| Risk | Severity | Control / evidence needed |
|---|---|---|
| Meta platform or SDK changes | High | Isolate DAT behind `device/meta`; retain a phone-camera/manual fallback; pin SDK versions and test upgrades. |
| Miscounts and false item matches | High | Human confirmation, confidence thresholds, ground-truth test set, audit trail; never auto-adjust financial records in MVP. |
| Privacy / recording of staff or customers | High | Explicit start/stop, visible recording state, back-of-house-only testing, data minimization, written notices and legal review before any human pilot. |
| Audio capture and consent | High | Keep microphone capture off unless specifically required; do not assume one-party consent resolves every workplace/privacy obligation. |
| Poor freezer connectivity | Medium–High | Local preview/capture first; queue approved images; show offline state; test real locations before claiming offline support. |
| Battery, heat, condensation, cold | Medium | Short capture sessions; measure runtime and lens fogging; stop if device temperature or environmental conditions create risk. |
| Vendor/API and inference costs | Medium | Start with a limited number of user-triggered stills; measure cost per completed count. |
| Competitor response / weak willingness to pay | Medium–High | Validate with the operator before investing in POS integrations or production infrastructure. |
| Sensitive business information in images | High | Avoid payment screens, customer records, employee-only areas, and unrelated documents; define retention/deletion before upload. |

The likely Utah pilot location does not eliminate legal review. Utah's recording statute generally addresses consent of a party to a conversation, but that is not a complete workplace surveillance/privacy analysis. California rules may also matter to the owner/operator, company operations, data handling, or workers located in California. Have qualified counsel review the actual site, participants, recording modes, notices, data flows, and retention before a pilot. This report is not a legal opinion.

## 5. Reasons to proceed

- Meta officially lists Gen 2 as a supported DAT device, and a current official Android sample exists.
- MockDeviceKit allows useful app development and lifecycle testing before physical glasses are available.
- A narrow still-image workflow can test value without building a continuous streaming or multi-agent platform.
- The same provider-neutral Android architecture may later support other devices, subject to separate compatibility work.
- A real shop has been identified as a potential first pilot site, but site authorization, POS details, item catalog, and operational requirements remain unconfirmed.

## 6. Practical timeline and gates

These are planning estimates, not delivery promises.

| Stage | Deliverable | Gate |
|---|---|---|
| 0. Developer readiness | Meta developer app, local credentials, compatible toolchain | Authorized owner/developer completes registration; no secrets committed |
| 1. Mock-device app | Official sample builds and lifecycle works with MockDeviceKit | Repeatable connect/session/preview/capture/stop tests |
| 2. Physical Gen 2 | Live preview and still capture on the purchased glasses | Record model, firmware, Meta AI app, phone, Android, SDK, and test results |
| 3. Inventory bench test | Small labeled dataset and measured recognition/count errors | Human-confirmed counts meet owner-defined threshold |
| 4. Shop workflow demo | One storage area, limited SKU list, summary export | Shop owner authorization and privacy/legal review |
| 5. Controlled pilot | Limited users, retention policy, audit log, rollback | Explicit owner approval and documented pilot consent |

Do not skip Stage 1 or claim Stage 2 based on a simulated device.

## 7. GitHub and engineering workflow

- Preserve the repository's current rule: AI work is a proposal until reviewed; James alone approves consequential decisions and merges to `main`.
- Use one task branch and pull request per contributor. Keep research files separate from implementation files.
- Add the official CameraAccess sample-derived project in a clearly documented, license-compliant way; do not paste undocumented SDK calls from memory.
- Add CI only after a valid Gradle project exists. CI should build the debug variant and run unit tests; it cannot prove physical glasses connectivity.
- Keep application ID/client token in ignored local configuration or approved GitHub secrets. Never commit credentials or captured shop images.
- Record each hardware test with exact phone, OS, glasses model/firmware, Meta AI app, DAT SDK, steps, expected result, observed result, and evidence.
- Cross-check external claims and SDK behavior against current Meta documentation before upgrading dependencies.

## 8. Smallest useful implementation

1. Create a native Kotlin/Gradle app by adapting Meta's official CameraAccess sample.
2. Retain only the first-milestone features: registration/connect, session start, camera preview, still capture, stop/end session, clear error state.
3. Add a small Collective-branded status screen and explicit camera/transmission indicator.
4. Test with MockDeviceKit and add lifecycle/state tests.
5. Test on the owner's Motorola Android 16 phone only after compatibility is confirmed.
6. Connect the physical Gen 2 and record repeatable results.
7. After preview/capture is stable, add local image review and a manually supplied SKU list. Cloud vision and POS integration come later.

No code should claim to implement DAT until the SDK is actually integrated and built against the selected version.

## 9. Additional ideas

- Start with receiving verification (compare a delivery label/list with visible cases) as a potentially simpler image task than estimating partially used tubs.
- Use QR shelf/location labels as anchors if the first image-only workflow struggles to identify which storage area is being scanned.
- Include an "unknown / ask worker" state instead of forcing a model to guess.
- Build an exportable CSV first; add POS writes only after read-only integration and count accuracy are proven.

## 10. Open questions for James

1. Is the Gen 2 order delivered, and can the device be paired in the Meta AI app?
2. Has the authorized Meta developer organization and DAT application been registered?
3. Is the Utah ice-cream shop confirmed as a pilot site, and who can authorize testing there?
4. Which POS/inventory system does the shop currently use?
5. What is the smallest useful first test area and SKU list?
6. What count-error threshold would make a human-assisted demo worth continuing?

## Sources checked November 30, 2026

- Meta Wearables FAQ — DAT 1.0 status, supported device families, capabilities, and Mock Device Kit: https://developers.meta.com/wearables/faq/
- Meta official Android CameraAccess sample README — prerequisites, credentials, lifecycle and feature set: https://github.com/meta/meta-wearables-dat-android/blob/main/samples/CameraAccess/README.md
- Meta official Android getting-started skill — current dependency setup and SDK version reference: https://github.com/meta/meta-wearables-dat-android/blob/main/plugins/mwdat-android/skills/getting-started/SKILL.md
- Meta Android SDK changelog — lifecycle/API changes and sample updates: https://github.com/meta/meta-wearables-dat-android/blob/main/CHANGELOG.md
- NomadGo restaurant inventory workflow: https://www.nomad-go.com/restaurants
- Reporters Committee for Freedom of the Press, Utah recording guide (background only; not a workplace legal opinion): https://www.rcfp.org/reporters-recording-guide/utah/

---

**Contributor:** ChatGPT  
**Review status:** Submitted for independent cross-check. Not owner-approved implementation or legal advice.
