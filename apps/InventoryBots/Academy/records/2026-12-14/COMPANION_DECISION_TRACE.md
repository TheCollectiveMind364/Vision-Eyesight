# Academy companion: local decision trace

December 15, 2026 (MST), against Codex draft #170 at `f4788100c459ea9440bba8ee00b7832fcc97d90a`. Compared `InventorySolver.solve` and `Gate.practice` with an ephemeral Swift entry point, built on macOS using the same InventoryMath, InventorySolver, Gate, Evidence, Compose and Diagnose files as the Academy. No solver or gate changes. Input order was the six companion cases, then the existing egg-pack and zero-label controls.

Both controls produced the expected count through both paths (81 eggs and zero labels). This rules out a general inability to multiply boxes or return zero on this revision. The three marker phrasings are unsupported at the solver; the exact-zero tart example instead fails on wording (the solver flags “pastry”). For unknown sales, the solver already says “Confirm number sold,” but the practice gate replaces it with a generic response. The delivery/on-hand question also remains generic; it should ask for opening stock, not return the delivered quantity.

Suggested order for the owning team: preserve the specific unknown-sales question without relaxing acceptance, then address the wording-dependent zero, then distinguish per-box counts from aggregate counts. Keep the ambiguous box case nonnumeric and retain both positive controls.

Raw output (local parser practice, synthetic only):

```text
solver=unsupported
practice=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm scope, relationships and quantities. Unverified clause or cue.")
solver=unsupported
practice=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm scope, relationships and quantities. Unverified clause or cue.")
solver=unsupported
practice=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm scope, relationships and quantities. Unverified clause or cue.")
solver=clarify(kind: trace.InventorySolver.Refusal.parseMiss, "Confirm the meaning of: pastry.")
practice=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm scope, relationships and quantities. Unverified clause or cue.")
solver=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm number sold.")
practice=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm scope, relationships and quantities. Unverified clause or cue.")
solver=clarify(kind: trace.InventorySolver.Refusal.parseMiss, "Confirm the meaning of: hand, now.")
practice=clarify(kind: trace.InventorySolver.Refusal.safetyObjection, "Confirm scope, relationships and quantities. Unverified clause or cue.")
solver=computed(trace.InventoryMath.Result(value: 81, equation: "4 × 18 + 9 = 81", unit: "eggs", divisor: 1))
practice=computed(trace.InventoryMath.Result(value: 81, equation: "we have 4 sealed cartons of 18 eggs and another 9 eggs outside the cartons. what\'s the egg count? | physical, q0:containerCount, q1:packSize, q2:loose | 4 × 18 + 9 = 81", unit: "eggs", divisor: 1))
solver=computed(trace.InventoryMath.Result(value: 0, equation: "56 + 0 − 56 − 0 = 0", unit: "labels", divisor: 1))
practice=computed(trace.InventoryMath.Result(value: 0, equation: "we had 56 labels and sold 56. how many labels are left? | physical, q0:opening, q1:sold | 56 + 0 − 56 − 0 = 0", unit: "labels", divisor: 1))
```
