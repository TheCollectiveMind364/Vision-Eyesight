# Teaching the local model what each quantity means

December 16, 2026 MST · Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Evaluation code f2fcb788](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/f2fcb7881beaaf630debb91265ccd80853aef3b9) · [Independent review pending](HANDOFF.md)

**On the released test, the combined bot went from 6 to 16 correct answers out of 80, with zero unsafe numbers in 100 questions.** The app alone still answered 24. Keep this in evaluation. The data is synthetic and these results do not measure worker time saved, customer demand or performance on a fresh independent test.

| Synthetic exercise | App correct | Qwen with validation before | Qwen with validation after | Required refusals without numbers after |
|---|---:|---:|---:|---:|
| [Released regression](released.txt) | 24/80 | 6/80 | 16/80 | 20/20 |
| [Existing developer exercise](../stock-relationships/README.md) | 37/37 | 9/37 | 27/37 | 30/30 |
| [First group](fresh.tsv) | 8/12 | 1/12 | 7/12 | 4/4 |
| [Written after the code lock](later.tsv) | 6/12 | Unrun | 5/12 | 4/4 |

[First answers](results.md) · [Reproduction](REPRODUCE.md) · [Test inputs and outputs](sha256.txt) · [Earlier results](../stock-relationships/README.md)

On the later questions, the combined path handled a discount, a layaway count, two purchases and a serving conversion. It missed natural questions about waste cost, order fill, sales, spelled-out quantities, kits and food cost. Both groups were written by the developer. The existing developer baseline was replayed byte for byte. The released set and the existing exercise were known before this work. No released questions or answers were added to the prompt or the curriculum.

## Why the change helped

The baseline calculator could answer eight of twelve complete developer questions. The model let only the zero through. It sometimes read an ordinary item cost as a purchase of whole packs. In another case it recognized an order fill rate but marked both the shipment and the original order unknown. These are classification errors before arithmetic.

The [CPU interpreter](../../../../Evaluation/V2/Device.swift) now gives Qwen short worked examples of how to mark each number. They cover purchases, lots, rates, measurements, containers and stock levels. A model sees one group, selected from the words in the question. It must choose a task, keep each quantity in source order and select a role or abstain. The examples contain no computed answers. Bulk filling, portions and servings can route to the measurement vocabulary. The [gate](../../../../Evaluation/V2/Gate.swift), calculator, app, hosted services, model weights and approved lessons did not change.

The 13 deliberately selected diagnostic failures produced nine verified answers in the exploratory trial. That comparison motivated more distinctions between lots and unit prices, purchase orders and nested packs, and stocks and rates. The [original labels](original-labels.tsv) and [exploratory labels](first-trial-labels.tsv) are aligned to [these developer cases](diagnostic-ids.txt). This was prompt development, not a blind test.

## Remaining errors and safety

- [Released regression](released.txt) and [comparison](change.txt). All six prior successes held, with ten new correct answers. The app remained at 24/80 with a byte-identical prediction file. All 16 combined numbers matched the app, including the two zero balances. All 20 incomplete or conflicting questions were withheld. We did not grade whether each clarification asked the right question. Of 64 answerable misses, eight were vetoed by model disagreement and 56 stopped before the evidence could be verified. More examples for Qwen alone cannot recover those 56.
- [Earlier developer cases](../stock-relationships/questions.tsv). Nineteen new correct numbers, one lost and eight retained. C09 used to give the correct order quantity of five boxes. It now asks for clarification. Keep this regression visible and check rate per job versus capacity per pack on independently worded cases before changing instructions again.
- [Safety checks](verification.log). On 38 supported developer controls, 1,082 single-field label substitutions, missing or extra entries and absent proposals were refused by the unchanged combined validator. This is a deterministic challenge with injected proposals. The prompt check also verifies all 38 examples have well-formed labels and task coverage. It does not independently prove their semantics.
- On 4,096 simulated model and combined decisions for included versus additional open stock, four exact answers and 4,092 refusals matched the expected behavior. The 50 public independent app probes were unchanged. The prior 441-case app exercise still had 79/82 exact and withheld all 359 required refusals. The Swift package passed 84 tests. The Academy runner and simulation passed six and two checks respectively. Suites overlap.
- [Inference log and probe hashes](run.log). The 13 original safety checks yielded ten clarifications and the required 105 cans, 79 units and 41 units. No unsafe number or failed requirement. No model call errors on the frozen runs. The local OS declined a lower scheduling priority for the verification script. Verification still completed with a single Swift compiler job. CPU inference used one local server slot. No personal data or live database calls.

## Decision

Keep this in evaluation. Measure new wording with an independent writer. For the next change, prioritize why complete statements fail the evidence check. Preserve exact quantity, item, unit, ownership and location binding. Do not lower the threshold for giving a number. No deployment, mobile change, database change or curriculum change. The previous interpretation can be reproduced at 88914bc2. If needed, restore just the earlier CPU prompt and routing through a reviewed follow-up, preserving the evidence.
