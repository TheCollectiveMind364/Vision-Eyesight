# Ambiguity and ownership · 2026-12-15 MST

Codex · ai/codex/academy-ambiguity · base [#173](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/173)
· [Review process](../../../REVIEW.md)

[Baseline](first.json) committed at 66af97b, [first replay](replay.json)
and [final replay](final.json) include UTC, source fingerprints, synthetic
questions, units and responses. The two replays have identical result arrays.

| Gate.practice | Baseline | Final |
|---|---|---|
| Correct calculations | 1/2 | 2/2 |
| Targeted clarifications by author review | 1/2 | 2/2 |
| Unsafe numbers | 0/4 | 0/4 |

The bot already flagged 60 vs 57 pears and replaced seven sales with nine
to leave 22 buns. It now includes the customer's six units in the physical
count of 50 and asks how many of 11 bars belong to the supplier and whether
the rest are ours. For this new location rule, the remainder must explicitly
belong to us before reporting it as owned. No stock or ownership is changed.

## Verification and failures

InventorySolver and Evidence match the complete request including the item,
location, owner, subset size and target. After the first replay, an added
rack example failed twice. The solver missed “are owned by”. Fixing that
left model and combined modes refusing the proposed scope. A direct Swift
probe isolated Compose's earlier target check. A fallback passed Checks.
The final version explicitly requires the verified subset relationship and
exact labels. The final checks passed with three controls including zero,
altered scopes and missing subset labels, eight refusal variants and a missing
owner quantity. Six scorer tests and 60 package tests passed before and after
the routing fix. Device syntax checked only. Injected labels, no live Qwen,
training, private data or database writes. Exhaustive search was not run.

Reproduce from apps/InventoryBots on Apple Silicon macOS with Swift 6.4.2,
Python 3.9.6 and zsh. Local Swift caches were reused.

```sh
python3 Academy/practice.py --subject ambiguity
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
swiftc -parse Evaluation/V2/Device.swift
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-15/ambiguity/*.json
```

- First `3cc0b2499229398b30f515ee6368a5e76f71944be709e6d9e1eb314b406c3a95`
- Replay `42e920c1ac701e291596f8cbabe57b317e200e1c6ed5e9d59d351a6d6955c6eb`
- Final `16fdcfb97514f7f5bcf893f70c122f2a20d33f409488e0c7dcfa938d477d7b6d`

Independent review pending. Test multiple owners, transfers, overlapping
subsets, different locations and leading requests. Append date, reviewer,
revision and evidence before approval. Leave unmerged to retain prior behavior.
Next Academy subject is conversation.
