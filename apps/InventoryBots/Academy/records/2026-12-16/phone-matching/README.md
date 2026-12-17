# One inventory assistant, one active camera

December 16, 2026 MST · Codex · [App changes](https://github.com/TheCollectiveMind364/Vision-Eyesight/compare/34062a12e18e32a5a2226ec97b55f5eb0bccddec...88f898bb63461cd05fca234709492a9f4f24ff3f) · [Test results](CHECKS.md) · [Review pending](HANDOFF.md) · [Earlier database study](../turning-labels/barcode-study/README.md)

**A barcode request leaves the worker in the camera mode they chose.** With glasses, first ask them to turn one barcode toward the glasses and hold it steady. When a read fails, let them try again where they are. A close-up with the phone is optional. Never open the other camera automatically.

## Intended worker experience

The phone hosts one conversation, with the glasses or the handset as the selected camera. When the worker asks “What is this?” keep the question active while they turn the package. Give one useful answer or a short question such as “Is that a single or a six-pack?” Looking away must not save an answer.

If the worker asks to use the other camera, stop the first feed, discard its pending reads, verify access again and indicate which camera is live. Carry only the outstanding question within the same authenticated user, business and store. Require fresh product evidence. Never join two half-read codes across cameras. A switch of user, business or store, sign-out or the end of a session clears the conversation and the pending product. Voice input and spoken replies should follow the selected session with visible start and stop controls.

This is the design for a future connected conversation. This revision implements matching, feedback and refusal rules. It does not connect a voice session, a camera handoff or a hosted language model. No new microphone permission.

## What can be tried now

- **Inventory Bots and Android practice.** Scan a package, compare the front and show the flavor. One readable suggestion can improve while the view stays live. Choose **Use or edit name** to hold the draft. Ordinary phone keyboard dictation still works. Saving requires deliberate approval. A complete draft can be saved with its original fresh view. A replaced, incomplete or stale view requires a fresh scan of the exact code after approval. A saved name is never silently replaced. Raw lettering is available separately through Read label.
- **No clear barcode.** Two fresh, matching front observations can lead to a question about saved practice names. A shared brand, partial digits or an uncertain size cannot prove identity. A qualifying exact name and size can still give the existing one-view “Possible match” hint. Neither path writes stock.
- **Retail codes.** The Swift and Kotlin implementations compare complete, check-digit-valid 12, 13 and 14 digit identifiers with left zero padding. They preserve the original record. Distinct pack indicators stay distinct. A second hit, including a conflicting exact SKU, blocks a unique result. No padding for short IDs, arbitrary QR payloads or SKUs. Literal searches remain available for legacy identifiers. This is a local lookup. It cannot identify every new retail code in the world.
- **Glasses in Collective Vision.** Android's Check barcode uses the displayed preview after privacy filtering for up to eight seconds. It asks for a steadier view and only looks up a name with active business context. Apple’s Count test screen samples separate frames and checks full EAN-13 readings twice. It rejects partial OCR digits as product identifiers. The older Apple test flow still has a local test checklist and sample catalog. Keep that flow away from real stores. Its test identities do not come from Inventory Bots.

## Limits and release boundary

The two products share rules, with separate data and different screens. Android's glasses check is barcode-only. The Apple test detector also supports conservative whole-label matching and legacy literal formats. The practice library is device-local, accessible to other practice users on that device. It must never become a business catalog. The business lookup contract [requires company scope](../../../../../../docs/contracts/product-identification-result-v1.md). No public catalog request, new service, live database action, automatic stock entry, camera upload or photo archive was added.

The previous real label failed despite good synthetic scores. The new checks measure consistency and decision logic. They cannot establish physical reading distance, recognition accuracy on curved packaging, latency, speech quality or feature parity on hardware. The next decision depends on independently observed results.
