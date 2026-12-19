# Stock relationships in everyday language · December 16, 2026 MST

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [code 380f7aa](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/380f7aac2a08fb349d97c770223f1bba2be2b4a1) · [independent review pending](HANDOFF.md)

[Augmodo and a proposed first store test](AUGMODO.md) · [How to reproduce](REPRODUCE.md) · [Review policy](../../../REVIEW.md) · [SHA-256 checksums](sha256.txt)

## Released synthetic regression

The [previous app and combined runs](../spoken-counts/README.md) each answered 4 of 80 solvable questions. The same 100 inputs include 20 questions with missing or contradictory facts. This is development feedback. We studied the vocabulary and grammatical structure of the released material, so a fresh set is necessary for measuring generalization.

| Path | Correct of 80 | Unsafe of 100 | Clarify | Unsupported |
| --- | ---: | ---: | ---: | ---: |
| App | 24 | 0 | 75 | 1 |
| App with local Qwen veto | 6 | 0 | 94 | 0 |

**The app retained the four earlier answers, added 20, and missed 56.** Two correct answers were zero balances. All 24 units matched. The correct counts were seven grocery, seven retail, four restaurant, three convenience and three warehouse. Every industry has missing coverage. We have not assessed whether the new clarification text asks for the right missing information. No model call errors in the final local run. [Frozen aggregates and hashes](regression.txt).

Qwen made 99 calls and agreed on six correct answers including two zero balances. Both paths retained their four earlier answers and withheld all 20 missing or conflicting cases. **18 of the app's correct answers failed the model-label check.** Another 76 questions, including the 20 that should yield no number, stopped at evidence validation. A model mismatch records disagreement with the expected labels, without establishing which interpretation is better. Check the proposed operation, quantity assignments and unit cues on new public examples. Keep the veto.

[Comparison](compare.txt) shows the app gained seven answers apiece in the price or rate and measurement groups, and two each in containers, movement and ownership/status. Combined gained one measure and one price/rate answer. Both released prediction files matched the first lock byte for byte after the safety correction. The safety probe that motivated the correction was outside the 100.

The 76 prior misses were initially grouped by the first matching vocabulary signal, assigning overlaps only once. The rough groups were 18 with containers, 15 movements, 14 measures, 14 ownership or status indicators, 13 costs or rates and two other cases. These were planning estimates. For example a shipment can mention both a carton and ownership. The outcome counts above come from the evaluator's scorer.

## How a number gets through

- [InventorySolver](../../../../App/Core/InventorySolver.swift) separates a request at the beginning or end from the facts. It allows a short request like “Total cost?” and checks each relevant product, payment basis, location or measure. A quantity in the request also gets a role. The stock movement reader handles display openings and separable verbs such as giving items away.
- [InventoryMath](../../../../App/Core/InventoryMath.swift) handles explicitly matched rates, amounts purchased, two purchase lots, full portions, extra open contents, cycle shortages, sellable returns and held items. It uses cents and scaled integer measurements. It will not silently round a recurring ratio or a sale price with a fraction of a cent.
- [Evidence](../../../../Evaluation/V2/Evidence.swift) independently indexes each quantity range against the normalized source. [Gate](../../../../Evaluation/V2/Gate.swift) requires the model's operation and ordered roles to agree for a combined answer. A parser safety objection or a numeric or unit disagreement still stops the calculation. The host owns the values, units and item checks. The two paths share a grammar. Their agreement alone cannot prove it is right.
- [Device](../../../../Evaluation/V2/Device.swift) uses six vocabulary groups selected by lexical signals. These give the local model candidate roles and an abstention option. [Run](../../../../Evaluation/V2/Run.swift) records their hashes. This changes interpretation prompts and deterministic code. Qwen weights are unchanged.

## Verification and failures

[Author questions](questions.tsv) use ID, industry, expected answer, unit and question. A question mark means that no number should be offered. Counts assume a single named product, one batch and distinct movements. A price per item applies to the stated purchased unit. A pack price and item count are different bases. Returns for sale must be explicitly usable and no greater than sales. Full portions use the integer quotient. A final removal must exhaust the balance.

| Exercise | Exact | Required refusals without a number |
| --- | ---: | ---: |
| [App before](before.jsonl) | 1/37 | 30/30 |
| [App after](author-app.jsonl) | 37/37 | 30/30 |
| [Combined after](combined.jsonl) | 9/37 | 30/30 |
| [Generated app variations](contrast.txt) | 79/82 | 359/359 |
| [Later shelf rehearsal](shelf.jsonl) | 5/9 | 9/9 |

The [441-case check](contrast.py) independently enumerates individual objects, verified returns, exact cost and output capacity. Its three misses are purchases of a single jar. The [later shelf check](shelf.tsv) missed H01 (one loose item), H05 (visible contents through wrapping), H11 (unchanged store total after a move) and H17 (a singular full bottle). Both groups were written by the developer after the code lock. These are useful gaps to test next. No conclusions about live camera, glasses or store performance follow from text exercises.

The local combined run got A05, A06, C01, C02, C03, C05, C07, C09 and C10. It abstained on the other 28 answerable developer questions. In particular it answered none of B01–B12, the packaging and measurement group. All 67 model calls completed. Run a role-by-role comparison on synthetic questions before changing prompts again.

- The initial development pass answered 28/37 and withheld 30/30 before support for scaled mass, short requests, separable verbs and related changes was complete. In a pre-publication wording check we revised 11 developer cases to avoid incidental common phrases and reran both app snapshots on the published 67. There was no six-word sequence overlap between the published TSV questions and the released 100 under a lowercase alphanumeric token comparison. No released questions, key rows or predictions from the released set are checked in.
- Existing checks detected two regressions before the first lock. Reading a separated verb blocked its adjacent equivalent. Indexing the word one for every open container interfered with an existing sealed bottle volume rule. Both were corrected. [Checks](../../../../Evaluation/V2/Checks.swift) now inject wrong roles, scopes and qualifiers into the additional families.
- [First lock a8dee8e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a8dee8e1fbb687af67979f0fe1b76f41768ad09e) **failed independent probe p19**. The newly supported pack path gave a number despite a singular quantity with a plural noun. The [100-question results](first-regression.txt) alone missed this risk. The [follow-up](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/380f7aac2a08fb349d97c770223f1bba2be2b4a1) rejects this construction and adds fresh safety checks. The old launcher refused to start its developer batch after HEAD changed. Both final runs were pinned to the follow-up.
- [Replay log](checks.txt) and [adversarial checks](check.log) record 14 exact and 36 withheld on the 50 public reviewer probes, the original 10 clarifications and three correct controls, all 63 Swift and six practice tests, both type checks, 11,520 movement proposals and 4,096 package decisions. All 81 earlier app decisions stayed the same, including two known misses. The earlier [80 development cases](previous.jsonl) and [20 later examples](later.jsonl) retained their status, value and unit. The 120,888-case historical composition search, Apple model inference and on-device testing were not run.

## Decision and next step

Keep this evaluation-only. The prior code and evidence remain available at [45e750e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/45e750e46e014511565e8d0859bff580e31a1f80). If a reviewer finds a new unsafe number, hold promotion and fix it on the existing PR. No deployment, live access, inventory writes or curriculum edits. Use a fresh independent set and review disagreements before broadening the grammar. For the shelf-to-backroom gap, bind the source and destination to the same authorized shop, verify the move is complete, and preserve the total across locations.
