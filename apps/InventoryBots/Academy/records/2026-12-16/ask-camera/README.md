# Ask camera · December 16, 2026 · MST

**Later on December 16, 2026 · [Paired iPhone and Android update](../android-counter/README.md)** · This record describes the earlier build. The current live practice feed no longer checks for faces. Keep people and private details out of the view.

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [live code 4e46c6e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/4e46c6e3017a5a1d08205fe052e3c672590f4989) · [independent review pending](HANDOFF.md)

## Try it on an iPhone

In InventoryBots, tap **Ask camera** and allow the rear camera. Hold one label steady. Counter starts reading automatically. Turn the product or point at another label without pressing a shutter. Choose **Read label**, **Read barcode**, **What size?** or type a supported question. **What do you see?** restores the overview.

When a single unfamiliar barcode is visible, tap **Check front label**, turn the same package around and pick a name from the lettering. Check both the number and the name before confirming. Show that barcode again. End the session with **Stop** or **Close** to clear the name. A different barcode or privacy block cancels the comparison. If the name is wrong or missing, cancel. There is no typed name, remote lookup or permanent product creation here.

## Changes and limits

- [Entry point](../../../../App/InventoryBots.swift) and [camera permission](../../../../Info.plist) belong to the iPhone practice app. Collective Vision, its camera owner, company data, the training curriculum and Qwen are unchanged.
- [Phone camera](../../../../App/PhoneProductCamera.swift) delivers upright rear camera pixels through [the privacy check and reader](../../../../App/CameraReader.swift). No raw preview layer. Face detections and unavailable checks withhold the whole view. Detection can miss faces or block pictures on packaging. Keep people and private information out of view.
- [Live questions](../../../../App/AskCamera.swift) and [session logic](../../../../App/Core/ProductObservation.swift) work locally. The preview samples at most 10 times per second. Separate recognition runs at most once per 0.85 seconds with one active read per session. These are limits, not measured throughput. The bot discards old requests, large brightness changes and readings aged 2.5 seconds or more. Similar backgrounds and motion can still mislead it. The brightness grid cannot establish identity.
- Apple Vision provides text, retail barcodes and optional broad classifications. The host checks digits and offers quotes, printed sizes and tentative object types. A valid code alone cannot identify an unknown product. Explicit single-line comparisons expire after 30 seconds. Up to 24 confirmed names stay in memory for this camera session only. Closing, stopping, backgrounding or ending the session clears them. No images, recognized text or requests go into the chat archive, a model prompt, a remote service or inventory.
- This is a local practice UI. There is no active store lookup and no verified SKU. See the [product identification boundary](../../../../../../docs/contracts/product-identification-result-v1.md) and [physical observation contract](../../../../../../docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md). Package text, a barcode and a generic class cannot establish instance count or pack membership. No count, stock movement or persistent association is permitted.

## Evidence and retries

[Checks and UTC record](checks.txt) · [commands](checks.sh) · [synthetic card](practice-label.svg) · [unit tests](../../../../Tests/CameraConversationTests.swift) · [checksums](sha256.txt) · [review policy](../../../REVIEW.md)

Run `bash Academy/records/2026-12-16/ask-camera/checks.sh` from `apps/InventoryBots` on a Mac with Xcode, Swift and Python 3. The script collects the commands run in stages. It requires no credentials, simulator boot or network. It uses the local compiler macro flags for this environment. The final [standalone test](ReaderCheck.swift) returns nonzero if the Vision runtime cannot read the synthetic card. The [separate module-width decoder](check-label.py) verifies the card's encoding independently of Apple Vision.

| Stage | Observed |
| --- | --- |
| [First version 5bd653a](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/5bd653a31d91bb1540ac95896a5f880e747acbb4) | 70/70 Swift tests. Xcode signed, installed and ran on an iPhone. Owner feedback confirmed a moving preview, frozen answer and incidental packaging text in place of a useful name. |
| Live update 4e46c6e | 74/74 package tests in 15 suites, including 11 camera tests. Isolated Swift 6 iOS type check and all three unsigned builds passed. Xcode signed, installed and reported the updated app running on the same phone with USB disconnected. |
| Synthetic card | Text and the 95 barcode modules verified. Three simulated face-gate decisions passed. Full Mac Vision fixture stopped at the face detector. No end-to-end OCR score. |
| Still open | Updated physical camera behavior, uninterrupted rotation, performance, recognition accuracy on unseen labels, session clearing on hardware and independent review. No field or production approval. |

The first test compile failed on a mutating call inside a Swift Testing macro. Moving the call outside the macro exposed deduplication consuming label lines twice and a stock command being classified as a count. Both were corrected before the first install. The live version initially failed the unreadable-evidence copy check. Restoring explicit uncertainty fixed it. The first isolated type check omitted the host notification declaration. The script now includes it. No privacy check was relaxed.

Command-line provisioning and device services were inaccessible. Xcode used an existing development team locally. The phone had to be unlocked for first launch. Personal signing changes were excluded from Git. Generic builds do not show simulator runtime behavior. Local SwiftPM cache and notification warnings were present. The Mac Vision detector could not load its inference plan. CPU and pixel-buffer diagnostics were also unsuccessful. The image stayed blocked. No private device identifiers, original footage, package details or personal logs are included.

**Decision** · Continue supervised practice only. The owner or a designated reviewer should record the [device checks](HANDOFF.md) before wider use. For rollback stop the camera and use text practice. To remove camera access from a future build, omit the separate entry point and usage key in a reviewed follow-up, retaining this record and commits. No schema or data rollback is required.
