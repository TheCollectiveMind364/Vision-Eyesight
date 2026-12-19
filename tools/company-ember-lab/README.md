# Master Inventory Bot · visual inventory lab

**Proposed workflow, December 14, 2026.** The worker asks their company's Ember what is visible. A vision specialist separates objects and packs. An inventory specialist uses the company's pack definition and the shared [InventoryMath](../../apps/InventoryBots/App/Core/InventoryMath.swift) calculator. Ember would present a suggestion for human review.

**Role clarification.** This lab builds the Master Inventory Bot. Each company uses the same inventory skills with its own authorized context. Ember is a future caller. The historical folder name remains for existing links.

The local `answerInventory` method accepts a visible, recorded or comparison request and returns a structured answer. It checks the active session and product even when called directly. The test harness prints the answer for inspection. No Ember service is connected.

Run the standalone simulation from the repo root with a Swift toolchain.

```sh
bash tools/company-ember-lab/check.sh
```

The printed conversation is scripted. This lab does not invoke Ember, Qwen, speech, a camera, a network service or a database. The fictional records exist only for the duration of the run. There is no stock update operation.

## What the demo checks

| Scenario | Expected behavior |
| --- | --- |
| Two shops, same fictional key, different packaging | One sealed pack and two singles give 8 units at shop A and 14 at shop B |
| A barcode without a tracked object | Ask for a count |
| Same tracked item repeated, or a bottle visible inside a sealed pack | Count once, without adding the contents again |
| Overfull pack, contradictory parent, mixed or unknown product | Request review |
| Replayed frame, camera change, pause or lost view | Discard outdated evidence. Do not accumulate counts across views |
| Foreign company, worker, location or revoked session | Deny the request |
| Support status | Only idle, ready or paused can be serialized through the health field |

The 29 checks are synthetic. They exercise typed inputs **after** tracking. They cannot tell whether a real camera assigned the right identity. Each view is a separate estimate. Switching sources starts a new session and no totals are combined. The five-second window and 1,000-track cap are lab choices.

## Before connecting devices

1. Follow the [observation contract](../../docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md). Test physical bounding boxes, identity confidence, ambiguous reacquisition and parent associations on both devices. Keep raw frames and label text out of the assistant.
2. Replace fixture scopes with verified server-side worker membership and location permissions. Check revocation on every request. Resolve catalog and packaging on the server. Local UUID checks do not establish authentication or database isolation.
3. Review a separate integration plan under [Ember boundaries](../../Ember/architecture/BOUNDARIES.md). Keep the public website assistant separate. Decide consent, frame lifetime, voice output and access logging before enabling a connector. Require named human confirmation for inventory changes.
4. Keep support diagnostics separate from company content. No support impersonation, customer inspection or remote repair is implemented. Define audited, expiring access before handling customer-specific incidents.

This lab leaves the app, Ember service and live systems unchanged.

## Synthetic frame association

The same command now also runs 45 checks before and through the existing
[iOS tracker](../../apps/collective-vision-ios/CollectiveVision/Count/PhysicalInstanceTracker.swift).
These are simulated rectangles in one normalized image space. They contain no
pixels. The worker asks about a single product. Only distinct individual objects
with one smaller, fully enclosed matching label each can qualify. Package
geometry, mixed products, overlapping boxes and uncertain identities require
review. The separate track fixture can still exercise pack arithmetic. A session
cannot mix these two input paths.

The lab requires two consecutive frames, increasing capture times no more than
two seconds apart, and a one-to-one match at the tracker's overlap threshold.
It reports a current view, never a sum across frames. Losing confirmed evidence
requires a new scan. Confidence minimums (0.8 object and 0.9 identity) and the
64-object cap are uncalibrated lab choices. No device, detector, permission,
privacy filter, customer login or live assistant is exercised.

## Visible versus recorded stock

The worker can ask three kinds of questions about the product selected by the
fictional host. The deterministic router in StockQuestions.swift accepts a
limited set of phrases. It does not interpret arbitrary speech.

| Worker question | Source |
| --- | --- |
| How many can you see? | Latest verified view within five seconds |
| What's on record? | One matching company, location and product fixture, with revision |
| How does that compare to the system? | Both sources, displayed separately |

A view with two units and a record of twelve does not prove ten are missing.
The lab cannot establish complete location coverage. It never computes a
shortage from partial visibility. A blank or ambiguous view clears the previous
answer. A newer record requires a fresh observation before comparison. A zero
record is valid. Absent, conflicting or invalid records provide no quantity.

Run the same check script for 29 company, 51 frame and 33 stock question
checks. Six frame checks exercise the question router with the tracker. These
are known synthetic examples. The records are fixed in memory for each desk.
No app database, microphone, model or real camera is connected.
