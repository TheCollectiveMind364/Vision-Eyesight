# Clarification review · 2026-12-15 MST

Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177)
· tested 41eddbc against 188c6ee · [review process](../../../REVIEW.md)

[Six changed responses and replay SHA-256](changes.json) relative to the
[previous results](../natural/results.json). The comparison checks all 81
records. It allows only these six explanation changes. The safety section
compares grades because the external questions stay outside the repository.

Author grading against [the existing criteria](../fresh/cases.tsv) improved
from 2/8 to 8/8. G6 reconciles the slip with the package count, R5 asks for
usable volume, C5 asks for the consigned share, C6 requests the whole-store
count, W5 asks about overlap, and W6 asks for items per carton. G5 and R6
were already targeted. No change to the answer key, scorer or numerical path.

- 24 known questions, 10/16 exact, six missed, eight clarifications requiring
  review, zero unsafe numbers. All four follow-ups unchanged.
- 36 Academy cases, 25 exact, ten clarification cases and one disputed miss.
- Ten external safety probes clarified and all three controls passed.
- Checks passed including six new synthetic requests and eight counterexamples.
  Model paths used injected labels. No live model, customer data, device or
  database access. Six scorer tests, 60 Swift tests and macOS type-check passed.
  The exhaustive proposal suite was not repeated for these refusal-only changes.

## Reproduction

Apple Silicon macOS, Swift 6.4.2, Python 3.9.6, zsh in apps/InventoryBots.
The original run reused local caches. Use the unchanged external probe files.

```sh
set -e
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
r=Academy/records/2026-12-15
python3 -B "$r/natural/replay.py" "$d" "/Applications/Collective vision/safety-probes"
python3 "$r/clarifications/compare.py" "$d/results.json" | diff - "$r/clarifications/changes.json"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
```

Independent review pending. Regrade the six replies and try different wording
with mixed products and already-supplied facts. Record revision, reviewer and
date before release. Leave the draft unmerged to retain prior behavior.
