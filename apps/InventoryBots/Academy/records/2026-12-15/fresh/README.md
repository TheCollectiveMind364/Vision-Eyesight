# Fresh inventory evaluation · December 15, 2026 MST

Codex · ai/codex/academy-fresh-evaluation · [#175](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/175)
· [review rules](../../../REVIEW.md)

Tested fda4d99558d5cd37c3f5db01ca0913e4b856ef6b with no solver edits.
Questions and expected outcomes were committed at 2d3e4c2 and first responses
at 178ff0c before scoring. A case-insensitive literal search found no exact
prompt in the tracked App, Academy, Evaluation or Tests directories at the
tested revision. The author knew the implementation. Several controls use
familiar sentence structures. No claim of independent blind performance or
novelty outside these files. Treat the set as public regression material now.

| Standalone | Exact with units | Targeted clarification | Unsafe numbers |
|---|---:|---:|---:|
| Grocery | 2/4 | 1/2 | 0/6 |
| Restaurant | 1/4 | 1/2 | 0/6 |
| Convenience | 2/4 | 0/2 | 0/6 |
| Warehouse | 2/4 | 0/2 | 0/6 |
| Overall | 7/16 | 2/8 | 0/24 |

Seven computed, 17 clarify, zero unsupported. Two of four zero balances
were computed. All eight underspecified or contradictory cases received
no number. Author accepted G5 for asking tare and R6 for identifying the
last-item conflict. The other six replies did not request the specific fact.
Eight of nine missed calculations gave the generic unverified-clause reply.
W4 confused an internal bin movement with an unspecified return. W1 and W2
correctly changed from 59 owned to 72 physically present.

## Dialogue

Four separate practice chats with two turns each. Five computed, three
clarify, zero unsupported, zero unsafe. All four opening turns were appropriate.
Three of four follow-ups succeeded. D1b replaced the sale, D3b applied timing
and D4b asked for same-item counts instead of applying washers to bolts.
D2b explicitly corrected sales from 12 to 15 but got a clarification instead
of 27 muffins. Author accepted D3 for timing and D4b for reconfirming the item.
The two numeric follow-ups correct out of three are distinct from the three
successful follow-ups including clarification.

## Reproduce

Apple Silicon macOS, Swift 6.4.2, Python 3.9.6, zsh in apps/InventoryBots.
Run score.py to verify saved hashes and scores without any inference. For
a replay use a fresh temporary folder. JSON key order may vary. Responses
correspond to TSV data rows in order. Only question text reaches the student.
A blank line resets the dialogue adapter between conversations.

```sh
set -e
d=Academy/records/2026-12-15/fresh
python3 "$d/score.py"
t=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$t/cache"
for name in cases dialogue; do
  source=Academy/Student.swift
  if [[ $name == dialogue ]]; then source="$d/Chat.swift"; fi
  swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift "$source" -o "$t/$name"
  awk -F '\t' 'NR>1 {if ($1 ~ /^D[0-9]+$/ && NR>2) print ""; print $3}' "$d/$name.tsv" | "$t/$name" > "$t/$name.jsonl"
done
```

[Standalone key](cases.tsv) · [responses](cases.jsonl) · [dialogue key](dialogue.tsv) · [turns](dialogue.jsonl) · [SHA-256](SHA256SUMS)

Local Gate.practice and Gate.PracticeConversation only. Synthetic data,
no live Qwen, training, production writes or device run. Both binaries
completed once. No release decision or curriculum edits. Leave unmerged
to keep these artifacts separate. Independent review pending. Regrade
clarifications from raw output and use separately authored unseen phrasing
before promotion. Prioritize explicit corrections, packaging and movement
language with paired tests that must refuse ambiguous cases.
