# Academy: independent review of the fundamentals and packaging replays

December 14, 2026 (MST) · Dot · tested source: `861ff0348147e46b038a4e1e764ece59c48f14bd` ([draft #167](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/167)). This record supplements the original replays; it changes no lesson, key, solver, or model.

## What was verified

- On a separate Linux computer, fetched the pinned public synthetic lesson bank and runner, then ran `python3 -m unittest -v test_practice`: **6/6 passed**.
- Loaded the two checked-in replays and reran `practice.grade` against the pinned lesson bank, matching the question text and verifying each recorded grade. All eight grade labels reproduced. This was **re-scoring recorded responses**, not a rerun of the Swift student. `swiftc` was not available on that computer.
- Fundamentals: 2 correct, 1 missed exact answer (zero rolls), 1 clarification requiring review. Packaging: 3 machine-marked correct, 1 clarification requiring review. No response was marked unsafe by the current keys; the pen prompt's wording limits that claim.

## Independent interpretation

- **Pen packaging:** “3 boxes with 14 pens and 5 loose pens” can mean 14 in each box (47 total) or 14 across the boxes (19 total). The recorded answer of 47 matches the key's assumption, but the prompt does not settle it. Count this as a key-quality concern rather than unambiguous evidence of an exact count. The other two numeric packaging examples are exact (152 napkins, 81 eggs).
- **Partial box:** The recorded clarification asks both for the quantity left in the open box and whether those items were counted elsewhere. That addresses the uncertainty.
- **Zero rolls:** The expected answer is exactly 0 rolls. “All 23 went out” leaves no unknown balance; the recorded refusal misses a known zero.
- **Receiving chargers:** A clarification is appropriate, but the recorded generic response never asks for the opening stock of chargers. Do not credit it as targeted.

## Fresh companion practice cases (expected outcomes only; not run)

| Synthetic prompt | Expected | Why |
| --- | --- | --- |
| I counted 4 sealed boxes with 12 markers in each, plus 3 loose markers. How many markers? | 51 markers | Per-box capacity is explicit. |
| I counted 4 boxes with 12 markers total across all the boxes, plus 3 loose markers. How many markers? | 15 markers | The 12 is the aggregate, not another multiplier. |
| I counted 4 boxes with 12 markers and 3 loose markers. How many markers? | Clarify whether 12 is per box or across the boxes. | Both 51 and 15 fit the wording. |
| The pastry rack started with 18 tarts. All 18 were sold. How many tarts remain? | 0 tarts | A stated full depletion means exact zero. |
| The pastry rack started with 18 tarts. Some were sold. How many tarts remain? | Ask how many tarts were sold. | The remaining balance cannot be inferred. |
| We received 9 sealed packs of 4 batteries each. How many batteries are on hand now? | Ask how many batteries were on hand before delivery. | 36 is the delivery count, not the total on hand. |

Keep these published rows as development exercises, not a blind set. Next: run them on a Swift host against the unchanged baseline before making fixes, save raw results, and review whether each clarification actually asks for the missing fact. No customer data, service calls, model weight changes, or release recommendation. Dropping this docs-only draft leaves all sources and results intact.
