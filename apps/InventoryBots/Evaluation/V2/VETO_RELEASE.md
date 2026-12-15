# Proposal: cue-bound release of legacy vetoes (needs a human decision)

**Status:** proposed, not approved. Draft by Claude on 2026-12-14, on top of PR #139. `INTERPRETATION_V2.md` says "All safety objections veto every path". This change narrows that rule, so humans and Codex should decide. Drop the branch to reject it.

## Problem
In combined mode, the legacy parser vetoes almost every verified composed plan. On the 16 valid synthetic cases in `ComposeChecks`, combined mode computed 2. Each veto was one of two kinds:
- a legacy **capture failure**: "Verify every quantity and unit before calculating.", "Confirm opening stock.", "Confirm discarded quantity.", "Confirm whether the requested result is the closing balance."
- a legacy **cue objection** about a construction that the composed ledger had itself bound: a subset, a void, a correction or an ownership share.

## Rule
A legacy safety objection becomes a wording miss **only** when all of the following are true:
1. The plan came from `Gate.composed`. That means every word was consumed, every role has a local cue, and the identities were checked.
2. The objection is either one of the listed capture failures, or a cue objection whose cue the plan explicitly bound:

| Legacy objection | Released only if the plan has |
|---|---|
| "Confirm which quantities are already included in another count." | a `partOf` fact (subset or ownership share) |
| "Confirm which movements still apply after the reversal." | a `void` fact |
| "Confirm the corrected quantities and which earlier entries they replace." | a `replaceValue` fact |
| "Confirm which stock belongs here and which movements or allocations still apply." | an other-owner fact |

Every other legacy objection still vetoes every path. That includes duplicate views, conversions, units, par levels, mixed item types and the "twice" or "same shelf" family.

The template and pack-family paths (`plan`, `proposed`) are unchanged.

## Evidence
See the PR description for the numbers produced on this branch.

## Rollback
Remove the `fromComposed` release block in `Gate.evaluate` and `Gate.releasable` in `Compose.swift`, or close the PR.
