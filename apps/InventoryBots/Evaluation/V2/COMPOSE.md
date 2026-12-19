# Compositional movement and ownership validators

**Status:** experimental, evaluation-only, synthetic data. Draft by Claude on 2026-12-14, based on `90cd1ed`. This isn't a release candidate. The pinned run 4 revision `0737a88` is unchanged.

## What it adds
`Compose.swift` adds `Gate.composed(_:_:)`. `Gate.evaluate` tries it after `Gate.proposed` (the pack family) and before the sentence templates. It verifies a model **proposal** (one role per host-indexed number) for two families:

| Family | Roles | Target |
|---|---|---|
| Movement balance | `opening`, `received`, `sold`, `issued`, `discarded`, `transferredOut`, plus `:partOf=qN`, `:replaceValue=qN`, `received:void` | "how many [noun] are left / remaining / on hand", or "closing balance [of noun]" |
| Ownership | `physical` total, plus `physical:other:partOf=q0` shares | "how many [noun] do we own / are ours" (owned scope) or "are there / do we have" (physical scope) |

## Rules the host enforces (the model never supplies values)
1. **Local cue per role.** Every number must be touched by a cue for its proposed role, for example `sold @`, `@ were comped` or `sent @ to the north store`. A role with no local cue refuses the question.
2. **Whole-text ledger.** After the target and every cue are consumed, only `and`, `plus`, `then`, `also`, `we` and punctuation may remain. Any leftover word refuses the question, including scope words (hold, other store, belong), time words (yesterday, today) and negation. So every scope cue is either consumed by a grounded role or blocks the question.
3. **Subsets.** `partOf=qN` needs an explicit "of those / them / these / which" next to the child. N must be the nearest earlier outflow, both roles must be outflows, and the children together can't exceed the parent. A child is never subtracted again.
4. **Corrections.** `replaceValue=qN` only for N = i−1, with an explicit cue directly between the two numbers (sorry, actually, make that, no wait, I mean). The correction keeps the parent's role and attributes exactly. Chains and repeats are refused.
5. **Voids.** `received:void` needs exactly one receipt in the question and one explicit void, cancel or reverse cue. A cue with no matching label refuses (rule 2).
6. **Ownership.** An exclusion needs "of those" plus a local third-party ownership cue (belongs to, owned by, consigned from, or "are the vendor's"). It can't exceed the total. The scope must match the question's own target.
7. **Values and arithmetic.** Values come only from host spans, and only plain integers are accepted. All arithmetic goes through `InventoryMath.calculate` (`.shift` or `.exclude`), which bounds inputs and refuses negative results.
8. **Everyday phrasing (added 2026-12-14).** An opening can name a storage place ("the cooler had 40 … this morning", "our pantry held 25 to start"). A receipt can be a truck drop-off. A discard can read "the last 7 got tossed at close" or "6 were crushed and thrown out". A target may ask "how many … are in the cooler" only when the opening count was taken in that same place; any other place refuses. Places come from a fixed list, so a word like "vendor" can never stand in as a place.
9. **Item nouns.** Only `units`, `items`, `pieces` or the noun named in the question's target may follow a number. "Closing balance?" with an unnamed noun refuses.

One change touches the existing gate: parser/proposal agreement now treats the legacy parser's generic `units` as equal to a count noun (`unitsAgree`). Weights, volumes, percentages and portions must still match exactly.

## Results (reproduce from `apps/InventoryBots`)
```sh
dir=$(mktemp -d)
swiftc -O -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,ComposeChecks}.swift -o "$dir/compose" && "$dir/compose"
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$dir/checks" && "$dir/checks"
```
- `ComposeChecks`: 16 valid proposals compute exactly in model mode. 39 adversarial or ungrounded proposals are refused in model and combined modes.
- **Exhaustive adversarial search:** every labelling the vocabulary allows, 120,888 proposals over 11 synthetic questions, produced no wrong number. Each correct answer is still reachable.
- Codex's existing `Checks` still pass.

## Limitations
- **Combined mode is still gated by the legacy parser.** It types most refusals as `safetyObjection`, so most composed plans are vetoed in combined mode. In `ComposeChecks`, 1 of 12 valid cases computes in combined mode; the rest are model mode only. Which legacy refusals are really wording misses is a decision for Codex and the humans. This branch doesn't weaken any veto.
- Not covered: numberless ownership ("the cases are the vendor's"), corrections that aren't adjacent, returns to stock, locations and moves between bins, packs combined with ownership, number words, articles ("a case"), decimals, and measures. All of these refuse.
- Cue vocabularies are English and deliberately short. A wording outside them refuses rather than guesses.
- No live model run on this branch. The model prompt and vocabulary in `Device.swift` gained general role descriptions (no examples), so the prompt hash changes.

## Rollback
The change is additive: `Compose.swift`, `ComposeChecks.swift` and this file. There are two one-line edits in `Gate.swift` (the `?? composed(...)` hook and `unitsAgree`), plus the vocabulary and prompt lines in `Device.swift`. Revert the branch's commits, or drop the hook line to disable the feature.
