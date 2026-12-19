# Reading inventory quantities in context

December 17, 2026 MST · Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Independent review pending](HANDOFF.md) · [Replay procedure](REPRODUCE.md)

**On the previously released 100 questions, the standard combined predictor now answers 19 of 80 complete questions correctly, up from 16.** It retained all 16, added three, and returned no unsafe number in 100. It still missed 61 complete questions. All 20 cases with missing or conflicting facts received no number. This is regression evidence. No fresh independent grade is available.

| Standard combined predictor | Earlier correct | Now correct | Required refusals held | Unsafe numbers |
|---|---:|---:|---:|---:|
| [Released regression](delta.log) | 16/80 | 19/80 | 20/20 | 0/100 |
| [Existing developer set](../../2026-12-16/stock-relationships/questions.tsv) | 27/37 | 29/37 | 30/30 | 0/67 |
| [New developer set](questions.tsv) | 3/16 | 8/16 | 8/8 | 0/24 |

All 13 original controls passed, including 105 cans, 79 units and 41 units. The released gains involved counting packages plus singles, pouring from full and partly used containers, and weighing open stock. The [app-only path](verify.log) still gave 24 numbers. Five of its answers remained blocked by model disagreement. The standard combined tests used [595f3147](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/595f3147523195af4cdc7f1335c859cbf76109ec). Later changes touched only the separate readback experiment and test evidence.

## Separate confirmation experiment

On the earlier 100 questions this experiment did not qualify any of the 76 remaining app refusals for review. It does not improve that first-turn score. On smaller developer exercises it could often ask one precise question instead of asking the worker to repeat everything.

| Developer group | Complete | Direct in app | More after simulated yes | Missed | Required refusals held |
|---|---:|---:|---:|---:|---:|
| [Conversational counts](conversation.tsv) | 12 | 2 | 5 | 5 | 8/8 |
| [New developer set](questions.tsv) | 16 | 11 | 4 | 1 | 8/8 |
| [Written after the first code lock](later.tsv) | 12 | 1 | 3 | 8 | 4/4 |
| [Measurement exercises](measures.tsv) | 6 | 0 | 4 | 2 | 6/6 |

In the final [e32393b0 readback run](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/e32393b014078e24c44d9d4ea5bdace634f18987) the measured examples recovered four of six complete cases, up from zero with the prior vocabulary. M01 still proposed a package count instead of servings. M05 never qualified for a suggestion. On the 16 later questions the first run had one immediate answer and two more after a simulated yes. The final run gained a third follow-up. This later group was written after the first lock and became regression evidence when I inspected the results. The remaining eight misses include informal timing, fractions and colloquial descriptions of taking stock. No unsafe number was observed in these exercises.

The same cases appear in different experiments. Do not add rows across the two tables. The confirmation path starts with the app, so its first answers do not measure standard Qwen accuracy.

For example, the worker can start with six loose pens, then mention three sealed boxes of eight. The proposed question keeps the three as the box count and the six as loose pieces. After a simulated yes, the result is 30 pens. The host also rejects assignments that would coincidentally give the right total with the wrong roles.

[Initial confirmation](confirmation/summary.log) · [Separate task description](serving/summary.log) · [Typed vocabulary](measured/summary.log) · [Opposite-order examples](contrast/summary.log). A missing reference for F11 stopped the first grading pass. Its original answer of 28 shirts stayed fixed. I added the missing role list and scored the saved predictions. F11 was withheld and counts as a miss. The first follow-up run had two additional successes over the previous day. One, A02, varied on repeat runs. Treat a single run as a snapshot.

## How a question is handled

**First answer.** The [local Qwen interpreter](../../../../Evaluation/V2/Device.swift) uses the unit beside each quantity. A dollar amount can be a price or cost. A measurement can be the supply, the amount needed for one serving or the remaining contents of a container. These clues narrow the possible meanings without assigning a single role, selecting an operation or calculating an answer. Each narrowed list retains at least two substantive choices and an unknown choice. The task still permits missing and conflicting evidence. [Run.swift](../../../../Evaluation/V2/Run.swift) records the hash of the additional instructions. The original Gate, solver and InventoryMath remain unchanged.

**One follow-up in a separate experiment.** [Readback](../../../../Evaluation/Spoken/Readback.swift) can assemble a proposed restatement from smaller pieces. It reuses the app's active and passive movement vocabulary. The target can precede or follow the facts. A box count and an independent loose count can appear in either order. Only these independent groups can change order in the calculation. Movement order stays chronological. For full servings, both the available amount and per-serving amount must refer to the same material. The host checks raw amounts at verified spans before letting the existing calculator convert the units.

[SpokenModel](../../../../Evaluation/Spoken/SpokenModel.swift) sees the normalized original words with quantity markers. It must independently agree on the item, operation and every role in source order. An unanswered first turn stays unanswered. Any proposed statement must itself pass the existing combined check and agree with the app. The harness then deliberately accepts every permissible suggestion to expose unsafe offers. Real software would require a worker's confirmation in the same session. Declining, editing, replaying or using a stale request cannot reveal a result. Nothing posts to a stock record.

## Checks and limitations

- [Verification](verify.log) includes 93 exact generated counts with injected correct labels, 534 wrong proposals refused and 126 unsafe or unsupported variations with no suggestion. The generated cases vary product, number, order and action, including ties where a wrong role swap would give the same number. These are deterministic checks, separate from live local model inference.
- The [quantity checks](FormChecks.swift) preserved all 143 expected roles in the exercised developer cases. The existing domain tests refused 1,419 invalid proposals on 48 positive controls. The prior 450 invalid labels, 84 session checks, 120 generated confirmations and 206 unsupported inputs still passed. Also ran the existing 50 independent probes, 441 contrast cases, 4,096 package decisions, 84 Swift tests and eight Python tests. Suites overlap. Do not add the totals.
- The initial comparison exposed a regression on availability. Guidance about returns also reached layaway questions. I removed the extra guidance and replayed the same sets. [Initial comparison](initial/summary.log) · [Final comparison](final/summary.log) · [Changes against the earlier run](delta.log).
- No private benchmark questions, keys or evaluator wording went into prompts, lessons or repository tests. The released set was already known. Its aggregate failure patterns informed the work. The author wrote the developer cases. None of these results is a fresh independent evaluation. Clarification quality still requires human grading.
- The change is confined to the offline evaluation and its dated records. No changes to model weights, approved lessons, live data, phones, camera or access policy. No new dependencies. Named approval is still required under [D-INV-03](../../../../../../docs/decisions/2026-12-09-inventory-approval-policy.md). For the earlier behavior use the predictor and readback at aad449d2. Preserve both sets of records.

[Checksums](sha256.txt) · [Scoring checks](integrity.log) · [Repository rules](../../../../../../AGENTS.md) · [Previous release-set baseline](../../2026-12-16/relationship-agreement/README.md)
