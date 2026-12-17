# Review a product name without holding the phone still

[Test record](CHECKS.md) · [Review pending](HANDOFF.md) · [Android preview](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49955065711). Sign into GitHub, open Artifacts, extract collective-vision-debug-apk and use app-debug.apk. The signed iPhone build needs a development install.

December 16, 2026 MST · Codex · [Current builds and release status in PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Previous practice library](../practice-profiles/README.md)

This change supersedes the name picker in the December 16 practice build. The camera stays live. Previously every movement or new reading could remove the choices before someone could tap. A separate text draft now keeps one front available for up to two minutes in the foreground.

## Try it on either phone

1. In offline practice, open **Ask camera**. Scan a fictional barcode and tap **Check front label**. Turn the package over so the name is visible and the barcode is out of view. You have 30 seconds to show the front.
2. When **Which name matches?** appears, you can lower the phone. Tap one of up to three suggestions. Compare it with the original lettering. You can edit it, type a different name or tap **Read front again** if the first view was incomplete.
3. Check the barcode and package details before tapping **Remember on this phone** or **Use name for this session**. Anyone using practice on the same installation can see saved names. A changed or expired view requires another scan of the same barcode within 30 seconds and before the draft expires. The app finishes when the code matches. Check the confirmation message.
4. Scan the code again after reopening the camera. Only a remembered name should survive. For an incorrect remembered name, show its barcode and use **Forget this product** before repeating the review.

## Limits

The suggestions use the most prominent eligible lines from one accepted front, ordered by position. A small shared English vocabulary can suggest a single extra or missing letter. Brand names, curved labels, small type and creative layouts can still be wrong. Original lettering remains visible. No customer lookup, external dictionary, photo retention, training or stock update is involved. Use fictional labels on a personal practice phone. This is a review aid and cannot establish that two sides belong to one product without the worker's check.

A different or invalid barcode cancels pairing. Stop, screen interruption, cancellation and session changes clear the draft. The original 2.5-second frame limit still applies to live answers. A draft is never a live answer. Session-only names clear on camera close. The standalone practice library stays separate from business inventory.
