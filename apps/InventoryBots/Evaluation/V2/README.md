# Offline safety experiment · not a Run 4 candidate

This is a partial executable subset of [the proposed design](../INTERPRETATION_V2.md).
Predict.swift remains unchanged. Only synthetic, single-workspace evaluation is supported.
No tools, history, writes to inventory, cloud fallback or answer key.

From apps/InventoryBots with the Swift 6.4 macOS 27 SDK:

```sh
set -e
dir=$(mktemp -d)
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Checks}.swift -o "$dir/checks"
"$dir/checks"
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Local,Run}.swift -o "$dir/run"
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

The narrow grammars cannot generalize to arbitrary clauses. The prototype
has no general ledger for free-form corrections, labels, rounding, conversion
factors, grouping or location changes. It refuses unsupported forms. Full
paired coverage, successful live inference, hardware identification beyond
architecture and all three control passes per mode remain release conditions.
