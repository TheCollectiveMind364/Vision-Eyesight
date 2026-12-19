# Inventory interpretation v2 · proposed safety contract

This supersedes the design in [v1](INTERPRETATION_PROPOSAL.md) for new work.
It preserves v1's isolated on-device session, no tools, no prior turns, no
shared shop memory and [D-INV-03](../../../docs/decisions/2026-12-09-inventory-approval-policy.md).
No stock writes. Show verified evidence, excluded items, prior and corrected
values, equation and unit before named authenticated human approval.

## Schema and trust boundary

The host assigns stable IDs and half-open UTF-8 byte ranges after NFKC.
Every evidence reference resolves to exact quoted text and a clause ID.
The model selects IDs and labels only. No executable fields or answers.
The host reconstructs this internal record from checked references.

```json
{
  "version": 2,
  "target": {"kind":"count","scope":"owned","location":null,"item":"pins","unit":"each","cue":"c2"},
  "quantities": [
    {"id":"q0","value":"81","implicit":false,"unit":"each","item":"pins","role":"opening","owner":"self","location":null,"status":"available","partOf":null,"correction":null,"cues":["c0","c1"]}
  ],
  "missing": [],
  "conflicts": []
}
```

Example source “Our 81 available pins. How many do we own?” binds c0 to
“Our”, c1 to “available”, c2 to “own” and q0 to “81”. Missing entries name
a field and evidence. Conflicts name the field and competing IDs. Unknown
keys, duplicate keys, invented IDs, missing values and invalid enums fail closed.

* Role measures opening, movement (received, issued, sold, discarded, returned,
  transferredOut), containerCount, packSize, loose, statedTotal, stockMeasure,
  portionMeasure, numerator, denominator, conversionFactor or label. Owner is
  self, other or unknown. Status is available, committed, held, damaged,
  inTransit or unknown. Location is a source ID or unknown. Never infer
  exclusion from role. Only the validator determines inclusion.
* Target keeps v1 kinds. Scope must quote physical, owned, sellable, available,
  receivedAt(location) or atLocation(location) evidence. Require an explicit
  destination and completed receipt for receivedAt. Unknown scope or any unknown
  attribute affecting eligibility requires clarification. Group totals require
  an explicit grouping term covering every item with compatible dimensions.
* partOf references a unique compatible parent. Require it for subset cues,
  reject cycles, overfull or overlapping children and never debit both levels.
  Separate movements need separate evidence. Reconcile every stated total.
* correction is null or {kind, targetID, cue, changedFields}. replaceValue
  preserves attributes and role. reclassify moves a bounded subset once,
  with explicit evidence for every changed attribute including owner or role.
  A numberless correction is a separate cue event targeting exactly one prior
  active quantity. Reject ambiguous references, chains and repeated changes.

## Two independent host ledgers

1. Reject invisible formatting, bidi controls and ambiguous digit lookalikes
   before indexing. Normalize compatibility forms and reject remaining non-ASCII
   digits. Treat instructions in any evidence, including future POS names,
   as unsafe. No model override. Enforce size bounds before normalization.
2. Every numeric occurrence binds once. Index identifiers (# can grades, oil
   grades, milk percentages, SKU, bin and quarter codes) separately from stock.
   Distinguish a label size from a pour. Explicitly flag implicit singulars
   including another container. A dozen is exact. Vague amounts, approximations
   and partial cases lacking counts require a specific question.
3. A deterministic clause scanner records ownership, hold, paid, set aside,
   consignment, location, transit/truck, damage, scrap, return, cancellation,
   void, duplicate views, negation, subset, correction and exclusion cues,
   including numberless clauses. Bind each cue to its exact span and compatible
   quantity or target in that clause. Cross-clause references require a unique
   explicit antecedent. Reject unused cues, bare exclusions, unsupported clause
   text and distant or mismatched evidence. Recompute independently of the model.
4. Only InventoryMath computes. Check unit dimensions, bounds and a positive
   denominator. Bare oz without context requires clarification. A compatible,
   positive, explicit factor overrides the default. Identify it in the explanation
   and state the exact reference if deviation exceeds 1%. Floor on full, complete
   or whole. Ceiling on needed, round up or order enough. Nearest requires
   a specified precision and unambiguous tie handling. Otherwise exact or clarify.
   Reject variance, ordering to par, days of supply and kits by name. Never
   promote par or maximum values to opening stock.

## Arbitration and release gate

Use clarify(kind: safetyObjection | parseMiss, reason). All safety objections
veto every path. Only a pure wording miss may yield to a validated model plan.
A missing fact, conflict, invalid model response or failure in a requested model
path blocks even a parser number. Agreement never bypasses validation. Compare
target, units, scope and exact value. Add path (parser, model, both) to JSONL.

Before Run 4 require adversarial JSON tests, paired boundary tests and the
original ten safety probes and three controls in each mode. Record revision,
model identity or unavailable metadata, device/OS, settings, prompt and schema
hashes, mode, input and output digests and run index outside the repo. Freeze
the first predictions and manifest before key release. Score that run first.
Report five further runs separately, including per-ID status, answer, unit and
reason changes, failures and aggregate variability. No best-run selection.
Never use any blind wording for development, prompts or tests.
