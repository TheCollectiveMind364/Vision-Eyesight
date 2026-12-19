# Offline safety experiment · not a Run 4 candidate

This is a partial executable subset of [the proposed design](../INTERPRETATION_V2.md).
Predict.swift remains unchanged. Only synthetic, single-workspace evaluation is supported.
No tools, history, writes to inventory, cloud fallback or answer key.

From apps/InventoryBots with the Swift 6.4 macOS 27 SDK:

```sh
set -e
dir=$(mktemp -d)
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$dir/checks"
"$dir/checks"
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device,Local,Run}.swift -o "$dir/run"
for mode in parser model both; do
  "$dir/run" "$mode" "$questions" "$dir/$mode.jsonl" "$(git rev-parse HEAD)" 0 Evaluation/INTERPRETATION_V2.md
done
```

Set questions to a synthetic JSONL path. Index 0 is the first run. Use separate
directories and indices 1 through 5 for stability runs. The manifest is a sidecar,
not the independent score.py receipt. Verify the revision and clean tree before use.

Path records requested mode. All modes first require whole-clause coverage and
matching number spans. Unknown text vetoes inference. The model only receives
a supported normalized question, with no identifier or industry. Its restricted
JSON projection is an array of scope then ordered ID:role strings with relation
suffixes. Arbitrary objects and extra fields cannot be represented. Compare
every entry to host evidence. Source numbers, units and relations stay host-owned.
Parser and both additionally veto legacy clarifications. Model never calls
the legacy solver. All three modes share InventoryMath. A failed model call
in either model mode means clarify, even if the parser has a number.

The original prototype could not generalize to arbitrary clauses. The original prototype
had no general ledger for free-form corrections, labels, rounding, conversion
factors, grouping or location changes. It refuses unsupported forms. Full
paired coverage, successful live inference, hardware identification beyond
architecture and all three control passes per mode remain release conditions.

## CPU evaluation revision

Use the Ollama-bundled llama-server on loopback with the pinned Qwen2.5 3B
GGUF. The script checks the weight digest, starts one CPU-only server with no
GPU offload, verifies the model name and stops the server on exit. Use an
external new output directory. Pass only synthetic questions.

```sh
bash Evaluation/V2/cpu-run.sh "$weights" "$probes/probes-and-controls.jsonl" "$out"
python3 Evaluation/V2/compare.py "$probes" "$out"
```

For a new blind evaluation choose **both** in advance and run only that mode
with index 0. Freeze with the independent harness before key release.
Keep the first result. Use five separate output directories for stability
indices 1–5. Never mix CPU and Apple results. The Apple path is still the
default of the standalone Swift binary when VISION_ENGINE is unset.

The model receives marked spans and a vocabulary, never the answer key.
The validator checks exact roles and full clause coverage. Evidence.swift
adds scoped subsets, location matching, unambiguous receipt cancellation,
conversion factors, item groups, rounding and label recognition. Checks.swift
uses injected evidence for logic tests. Live inference is measured separately.
Unsupported clauses still stop before inference. Unknown wordings, locations
outside the supported grammar and mixed operations can therefore be refused.
Hardware or model metadata unavailable to the runtime is marked unavailable.

## Proposal-first evaluation

Model-enabled modes now submit normalized data with 1–12 indexed quantities
before selecting a sentence plan. Gate.proposed verifies reordered pack clauses
by role and rejects unconsumed text. Other families still require the existing
whole-clause evidence checks. A parser safety objection always vetoes both mode.
Only a typed wording miss or unsupported parse permits a verified proposal.
This revision is experimental. Do not treat model calls as successful answers.

Fixed unit definitions reject any mismatched factor. For lb and kg or US
fluid ounces and mL only, accept a stated approximation within 1% and disclose
it. See [NIST Handbook 44, Appendix C](https://www.nist.gov/system/files/documents/2024/01/14/NIST%20HB%2044%202024%20Appendix%20C%20General%20Tables%20of%20Units%20of%20Measurement.pdf).

### Interpreting refusal counts

Each new run manifest includes one terminal stage per row, aggregated as
`stage.*` counts. These counts sum to the question count. The predictions
format is unchanged. No model response text is logged.

- `input` means normalization refused the input.
- `evidence` means the host could not verify a complete interpretation. A
  missing grammar rule, an invalid proposed relationship, or an ambiguous
  question can all stop here. This alone does not identify a model error.
- `parserVeto` is an explicit calculator objection. `parserMiss` means a
  parser-only run lacked an independent calculation.
- `modelUnavailable` means no response reached the comparison.
  `modelMismatch` includes malformed responses or roles different from the
  host's independently bound plan.
- `arithmetic` indicates a failed calculation. `disagreement` indicates
  conflicting answers or units. `computed` still needs independent scoring.

For a narrowly recognized spoken balance or pack count, InventorySolver
reads the complete utterance and validates a canonical calculation. Gate
separately binds the original words and quantities, including item and
target. Model-enabled paths still require the model's exact role sequence.
The original question is never rewritten for the model or for Gate.

### Requests before the count

For a single-item movement balance or pack count, a request can precede
the facts as a separate question, a colon heading, or an "if" or "given
that" clause. A shorthand balance request requires an item named in the
opening. No quantity may be part of the movable request.

Only the grammar matcher changes the position of the request. The model
gets the original normalized text with indexed quantities. Gate verifies
the number, order, offsets, values, units and roles against the original
source, and records the original source in the equation. The comparison
with the model and the legacy solver is unchanged. The new checks pair
each supported example with a trailing request and test altered scope.

### Spoken corrections

The spoken movement parser accepts one explicit correction directly after a
quantity using "sorry", "make that" or "I mean". Both original and replacement
remain indexed. The independent calculation uses the replacement once. Gate
checks the original phrase, same role and adjacent reference. Model-enabled
runs must agree on both labels. This does not authorize changes to inventory.

### Station and movement context

Single-item spoken balances support a controlled set of station headings,
an item heading matching the requested noun, display placement tied to the
same station, and midday movement qualifiers. Added stock must have an
explicit addition verb, amount and "more". The verifier independently
matches source tokens and checks that the spoken roles agree. Unknown
headings and additional locations are not stripped as punctuation.

Clarification-only rules now handle missing demand forecasts, non-noun
question words and inconsistent item totals without requiring "total".
These rules cannot produce a computed answer. The station and item
vocabulary remains finite, and numeric clock times are not supported here.
