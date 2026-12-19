# Independent review requested

December 16, 2026 MST · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · App 88f898bb · Pending · [Checks](CHECKS.md)

Keep inputs synthetic. Do not record a worker, location, real stock list or account. Test each OS separately and note hardware, OS, build, permissions and what was actually observed.

1. Run the checks and try a different pair of fictional packages with similar branding. Show a single and its multipack, a size change, glare and two barcodes at once. Log incorrect identities separately from misses. An ambiguous read cannot silently select the first product or modify inventory.
2. Try a blurry front followed by a clearer one. Compare before tapping the name, during an edit and after lowering the camera. A different flavor, a changed barcode or a late reply cannot overwrite an edit. Confirm that a practice label never shows up in a business lookup.
3. With supported glasses, cover the barcode for the entire read. Check that the phone camera never opens, a retry is possible and no stale product appears. Try a stop, failed frame, disconnect and background event mid-read. Repeat with a fresh single code and with conflicting codes. Compare against the phone with the same fictional packages.
4. Repeat the same code across two synthetic businesses and a switch back while a reply is in flight. Review the legacy iOS Count demo catalog before enabling any customer mode. Confirm no loaded sample can be presented as a store fact. This is a release blocker for customer use.
5. Once speech and handoff exist, independently check current camera and microphone indicators, audio routing, interruption handling and switching between camera modes by choice. Preserve the question only inside the same authorized session. Reject late replies from the previous camera.

Report attempts, correct identities, false matches, unclear results, time to answer, unintended switches and writes. Put dated results and blockers on the same PR. No approval is implied by the developer checks.
