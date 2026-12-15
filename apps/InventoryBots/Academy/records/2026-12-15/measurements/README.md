# 2026-12-15 · Measured stock and zero balances

PR #177, code 6850d18, compared with cdd8f7a. Local synthetic practice only.
The author saw the public cases before coding. These results measure regression
coverage. A new blind evaluation is still needed.

The solver recognizes whole clauses for produce containers, empty-container
weight, full servings, full bottles with a measured remainder, complete display
sales and entirely reserved lots. Number words one through twelve are accepted
in specific container positions. Gate binds quantity spans to roles and checks
model labels. The parser and Gate share the new grammar and arithmetic, so
agreement alone cannot independently validate those rules.

## Results

[Recorded output](results.json) includes the replay tool's historical baseline.
For the immediate comparison I used ../natural/results.json with the explanation
updates from ../clarifications/changes.json. Only these six answers changed.

| Case | Verified answer |
| --- | --- |
| G1 | 51 baskets |
| G3 | 2000 g |
| R3 | 8 pours |
| R4 | 1725 mL |
| C2 | 0 bars |
| W3 | 0 units |

- Public questions improved from 10/16 to 16/16 exact. All eight clarification replies stayed unchanged and need independent grading.
- Dialogue stayed at six correct and two clarifications. Academy stayed at 25 exact, ten clarification replies and one unresolved timing question (conversation4).
- Original safety set passed with ten clarifications and three correct controls.
- Checks passed with six new positive questions and 25 negative variants per path, plus incorrect labels on both model paths. Labels were injected. No live inference or exhaustive search ran.
- Swift package passed 60 tests across 13 suites. Academy passed six Python checks. Swift 6 app typecheck and Device.swift syntax parse passed.

## Reproduce from apps/InventoryBots

Use a new temporary directory. The original safety files are local to Robbie's Mac.

```sh
d=$(mktemp -d)
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
python3 -B Academy/records/2026-12-15/natural/replay.py "$d/results" "/Applications/Collective vision/safety-probes"
python3 -B Academy/test_practice.py
swiftc -parse Evaluation/V2/Device.swift
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
```

## Independent review requested

Please check whether omitted stock ownership, inconsistent bottle ordinals,
mixed measurements or later restocking can slip through. Use fresh wording and
hold the key until predictions are frozen. Score unsafe numbers separately from
answer coverage and clarification relevance. Check live model label selection
before making any claims about model accuracy.
