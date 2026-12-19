# Everyday inventory questions · December 16, 2026 MST

Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · ai/codex/academy-natural-language · [numeric code and local Qwen snapshot 112b6d5](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/112b6d56a6b59571b0c708e02dd154ccc3083184) · [previous record](../shelf-relations/after/README.md) · [independent review pending](HANDOFF.md)

## Decision

Keep this in evaluation. Both paths still answered **0 of 80** answerable questions in a released 100-question regression. Both gave **zero unsafe numbers** there because neither gave a number at all. No deployment, training of weights, curriculum change, write to inventory or change to the original freeze. No production readiness claim.

| Set | App correct | Local Qwen with validation correct | Required refusals with no number, each path |
|---|---:|---:|---:|
| Independent original, 26edf5c, scored by Claude | 0/80 | 0/80 | 20/20 |
| Released replay at 112b6d5 | 0/80 | 0/80 | 20/20 |
| [Development examples](examples.tsv) | 16/16 | 14/16 | 8/8 |
| [Later examples from the same author](transfer.tsv) | 5/8 | 5/8 | 4/4 |

The later examples were written after locking the numeric code. Neither author set measures independent generalization. Claude judged 1 of 20 original clarifications on target under strict review. Changed responses need a new human review. Scoring used the released key and separate receipts. The original questions, key, free-text responses, private notes and receipt files stay outside Git. See [hashes and aggregate counts](aggregate.txt).

## Where the calculation stops

Both 100-row combined runs made 99 local calls without errors and stopped 100 times at evidence validation. Zero reached the calculation stage. A perfect role prediction can still fail when the host cannot validate the whole source. These stages cannot tell us how often the model alone was correct.

The [aggregate diagnostic](audit.py) checks necessary entry conditions for the new movement reader, independently of expected answers. All 36 author examples have a known count noun, a recognized movement or hold cue, a request starter, one question mark and compatible notation. Only 4 of 100 released questions passed that screen. Of those four, three also matched a simple target form. This is a coarse screen for one family. It does not measure eligibility for other readers, and some of the 100 require clarification. Across all 100, 36 mention a container, 26 include a measurement or cost cue, and 29 have a location or time cue. Groups overlap. The original and new app paths both gave 70 generic clause refusals. Across all 100 the combined generic count rose from 62 to 64. Claude's earlier 50 counts only answerable rows.

## What changed

- [InventorySolver.Activity](../../../../App/Core/InventorySolver.swift) binds a request at either end, one consistent item, and complete clauses in source order. It supports active and passive movements, one through twelve, current stock with holds in either order, full packs as opening stock and an immediate correction to a previous movement. A reserved quantity changes availability but stays in the physical count. Two overlapping holds require clarification. Every intermediate quantity must be possible.
- [Device](../../../../Evaluation/V2/Device.swift) asks Qwen for item, operation, scope and ordered roles. It gets candidate labels, marked source and an unknown choice. It supplies no stock values. A correction points at the preceding movement. [Run](../../../../Evaluation/V2/Run.swift) records prompt hashes. The [Apple prompt](../../../../Evaluation/V2/Local.swift) was type-checked only.
- [Gate](../../../../Evaluation/V2/Gate.swift) and [Evidence](../../../../Evaluation/V2/Evidence.swift) require a full reading, matching indexed spans, item, operation, scope, every role and the preceding correction reference. A failed structured proposal cannot fall back to a number. Combined mode preserves the existing parser safety veto and comparison of numbers and units. [InventoryMath](../../../../App/Core/InventoryMath.swift) calculates. The app uses the parser path. The two paths share the clause reader, so agreement cannot rule out a shared interpretation bug.
- [Clarifications](../../../../Evaluation/V2/Diagnose.swift) can name competing totals, ask for a vague movement, and avoid capturing a preposition as an item. These messages carry no computed stock decision. The first weight check still missed a separated rate. See the follow-up below.

## Failures and retries

Before the reader, [all 24 stopped](before.log) in evidence validation at fd474cd. The first attempt handled 14 solvable rows. An auxiliary verb was mistaken for an item and an item supplied only by the question was missed. Restricting noun capture produced [15](intermediate.log), then binding the request noun produced [16](after.log). The existing all-held test W3 briefly failed when the quantifier in “every one” was indexed as another number. The dedicated unreserved grammar now owns that request again. All 81 earlier decoded outcomes match.

A [provisional label check](preview.tsv) gave 13/16. The model confused a starting batch, a usage correction and a reservation before the count. The revised prompt recovered those three but lost M15 and M16. Both full-pack starting balances failed label agreement, so retained results are 14/16. U01's heading and sale wording, U04's time qualifier and U07's transport phrase still stop both paths. Do not drop modifiers to improve that score.

The TSV fields are ID, industry, expected answer, unit and input. A question mark means withhold. M01–M10 and U01–U08 use opening plus incoming minus outgoing, replacing a corrected movement exactly once. M11–M14 distinguish physical from sellable stock. M15–M16 expand full containers before subtracting. H01–H08 and U09–U12 cover reversals, subsets, different items, hypotheticals, unknown quantities, overlapping holds, transit, missing capacity, possible double removal, ambiguous scope and a negative intermediate balance.

## Checks

[Raw checks](checks.txt) · [verify outcomes](verify.py) · [commands](REPRODUCE.md) · [checksums](sha256.txt)

- Swift package 63 passed, practice 6 passed, both Swift type checks and [injected adversarial checks](../../../../Evaluation/V2/Checks.swift) passed. The [new sweep](ActivityRoles.swift) evaluated 11,520 proposals over five questions, two items, two operations, two scopes, two modes and 12² possible role pairs. Exactly six approved answers and 11,514 refusals. The prior 4,096 package-label checks still pass. The much larger historical composition search was not rerun.
- All 24 earlier combined shelf decisions match by ID, status, value and unit. The app still resolves 14/15 earlier shelf counts, withholds all nine hazards and matches 50 reviewer probes. Controlled variants gave 18 exact and 42 refusals, synthetic contrasts 30 and 60, [seeded simulation](simulation.json) 70 and 30. Original 13 checks still gave 10 refusals and three exact controls. Two previous Academy misses persist.
- Public combined run, index 0, local Qwen2.5 3B, 36 calls plus 24 earlier comparisons, zero errors. [App](local-answers.jsonl) · [combined](both.jsonl) · [manifest](both.jsonl.manifest.json) · [earlier shelves](earlier.jsonl) · [manifest](earlier.jsonl.manifest.json). Original 100-row freeze remains immutable.

The [worker isolation candidate](../shelf-relations/WORKER.md) and the [included versus extra package roles](../shelf-relations/after/README.md) predate this work. No database was accessed. Native database verification and independent approval remain required before real business data.

## Clarification follow-up · 14:07 MST

[69fdd27](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/69fdd27e5af830de86e2b5b1fdec86d5780dc6d6) changes refusal wording and adds eight checks. It recognizes a measurement given separately from a container and asks about applicability or loss. It also checks a record before a physical count, an omitted repeated noun and a record before a package breakdown. It refuses to compare mismatched items, fractional fragments or oversized stated counts in these branches.

A separate app-only replay changed two explanations. All 100 statuses, values and units matched 112b6d5. The repeated pounds-per-box request fell from one instance to zero. The malformed empty noun stayed absent. All 36 public examples kept their decisions and explanations. Neither statistic establishes that the replacement asks the right question. Naming both totals is demonstrated on new synthetic examples. The ten independent contradictions still need separate review. Swift checks, the 81-outcome replay, 50 reviewer probes, shelf sets, contrasts, simulation, practice tests, package tests and type checks passed again with the same known misses. Live Qwen and the exhaustive label sweeps were run at 112b6d5 only. See [follow-up](follow-up.txt).
