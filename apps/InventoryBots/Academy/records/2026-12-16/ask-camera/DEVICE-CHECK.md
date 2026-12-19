# Live iPhone check · December 16, 2026 MST

Owner observation recorded by Codex · [live build 4e46c6e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/4e46c6e3017a5a1d08205fe052e3c672590f4989) · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177)

**Passed on one iPhone.** In InventoryBots → Ask camera, the owner confirmed the preview stayed live while the displayed answer updated. This resolves the frozen-view behavior for that test. The [initial record](README.md) predates this confirmation.

Counter uses [Apple Vision](../../../../App/CameraReader.swift) and [local question handling](../../../../App/Core/ProductObservation.swift). This check covers the interaction only. It does not establish product accuracy, frame rate, session clearing, Qwen inference or stock counting. The [remaining independent checks](HANDOFF.md) stay open. No media or product data was retained in this record.

## Returning to the product · December 16, 2026 MST

The owner backed away and returned to the scanned product. Counter appeared to suggest a bottle again. The exact message and whether the barcode was visible were unconfirmed. This observation alone cannot distinguish a new object classification from a session barcode match or an earlier answer remaining onscreen.

**Next check, pending.** Give two similar practice bottles different synthetic barcodes. Confirm a name for A only. Show A, a blank surface, B, then A again. Pause for three seconds on each. A’s name should disappear on the blank view and stay absent on B. With A’s barcode visible again, expect its session name to return. Repeat after closing and reopening the camera. The name should be cleared.
