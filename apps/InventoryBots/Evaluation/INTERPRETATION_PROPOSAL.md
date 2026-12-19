# Inventory interpretation v1 — proposed for safety review

**Draft only.** No predictor change or Run 4 candidate yet. Start in the
[synthetic practice app](../BOTS.md). The model labels evidence. A deterministic
validator decides whether a calculation is justified. Only
[InventoryMath](../App/Core/InventoryMath.swift) performs inventory arithmetic.

## Proposed internal JSON

Synthetic example invented for this proposal. “At dawn we held 57 filters.
We issued 19 filters. How many filters remain?” The host indexes numeric
occurrences q0 and q1 and sentences s0 through s2 in source order.

```json
{
  "version": 1,
  "target": {"kind":"balance","item":"filters","unit":"each","evidence":"s2"},
  "quantities": [
    {"id":"q0","value":"57","unit":"each","item":"filters","role":"opening","evidence":"s0","replaces":null,"reason":null},
    {"id":"q1","value":"19","unit":"each","item":"filters","role":"issued","evidence":"s1","replaces":null,"reason":null}
  ],
  "missing": [],
  "conflicts": []
}
```

All keys required. Reject duplicate or extra keys, trailing prose, invented IDs,
unknown enums and any answer, formula, tool or action field. Items must be
source phrases. Values are decimal strings copied from host-normalized tokens.
Targets are balance, count, portions, totalWeight or percentage. Roles are
opening, received, sold, issued, discarded, returned, transferredOut, inTransit,
otherOwner, containerCount, packSize, loose, statedTotal, stockMeasure,
portionMeasure, numerator, denominator, conversionFactor, correction or irrelevant.
Only correction sets replaces to an earlier ID. Only irrelevant sets reason
(productLabel or identifier). Missing entries name a required field and sentence.
Conflicts name the field and implicated quantity IDs. Neither can authorize a guess.

## Validation order

1. **Bind to the source.** Before inference, index immutable spans for every
   quantity, including number words, zero, grouped decimals, percentages, sizes
   and numbers inside identifiers. Preserve signs and units. Repeated values
   have distinct IDs. Require a one-to-one match of IDs, values and evidence.
   Ambiguous tokenization, fractions without support or unconsumed numbers block computation.
2. **Check meaning independently.** Check target, item, role cues, ownership,
   location, timing, negation and duplicate observations across all clauses,
   including clauses without numbers. Require evidence for each exclusion.
   Ignore a label only when independently delimited and irrelevant to the target.
   A transfer needs direction and receipt status. Never assume a return increases
   usable stock. Unknown scope, mixed items or unverified role assignments require clarification.
3. **Apply corrections once.** Require an explicit replacement cue and exactly
   one earlier active quantity with matching item, unit, scope and role context.
   Retain both in the explanation and substitute the new value only once.
   Reject chains, cycles, multiple replacements and ambiguous corrections.
   A correction here cannot reverse a recorded movement.
4. **Check the plan.** Select one allowlisted operation from the target and roles.
   Balance needs a starting count and signed movements. Count needs a complete
   container breakdown or direct count. Portions need stock and positive size.
   Weight needs count and weight per item. Percent needs a named numerator and
   positive denominator. Missing is never zero. Require known compatible units,
   explicit measurement systems and supported exact factors. Use checked arithmetic
   and explicit rounding rules. Recompute breakdowns through InventoryMath and
   compare every stated total in the same unit and scope. Never add a total to its parts.
   If an operation needs new math support, block it until separately tested.
5. **Decide.** Any validation failure, missing fact, conflict or model failure
   in model mode yields clarify with a specific field or competing readings.
   A verified model plan may compute when the parser cannot parse the wording.
   A parser safety objection blocks both paths. Separate safety objections from
   parse misses explicitly before enabling this path. If both compute, compare
   target, scope, normalized unit and exact value. Any disagreement means clarify.
   Reserve unsupported for requests outside the supported task.

## Privacy, review and evaluation

Use a fresh on-device Foundation Models session per question. Pass only the
question as untrusted data and host evidence IDs. No tools, history, customer
records, cloud fallback, keys or blind examples. Bind the request to the active
workspace outside the model and discard stale responses after a shop switch.

Show the worker the source, interpreted movements, exclusions, replacements,
equation and unit. For the example, show “57 filters at opening − 19 issued =
38 filters remaining.” Keep it a suggestion. [D-INV-03](../../../docs/decisions/2026-12-09-inventory-approval-policy.md)
requires named authenticated confirmation and server enforcement of manager,
two-person and reversal rules. The interpreter has no write authority.

Keep [Predict.swift](Predict.swift) JSONL unchanged. Freeze a separate manifest
with revision, mode, model identifier if exposed, OS/device build, schema and
prompt hashes, generation settings and input/output hashes. Mark unavailable
metadata explicitly. Freeze the first run before key release. Report subsequent
runs separately for stability, including changes in status, value, unit and
clarification reason. Never select the best run.

**Review before implementation:** Can a mislabeled exclusion bypass scope
checks? Can a correction silently change ownership? Which parser refusals can
be proven to be wording misses? Require synthetic paired tests for each boundary
and the prior safety probes before requesting a fresh blind set.
