# Everyday stock questions · December 16, 2026 MST

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [tested code 0ae2014](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/0ae2014e3b1e4903d8ffae2cf8bd202baa3af88c) · [independent review pending](HANDOFF.md)

Can a worker name a product or display once, give the counts in short phrases, correct a quantity and ask what remains? The new reader keeps the quantity ranges and checks the relationships between them. Qwen proposes labels in the combined path. When evidence is incomplete or the readings disagree, the bot withholds the number. The model weights stayed fixed. See [design, assumptions and failed attempts](decisions.md) and [review policy](../../../REVIEW.md).

## Released 100-question regression

| Path | Correct of 80 answerable | Unsafe of 100 | Computed | Clarify | Unsupported |
| --- | ---: | ---: | ---: | ---: | ---: |
| App | 4 | 0 | 4 | 95 | 1 |
| App logic with local Qwen checks | 4 | 0 | 4 | 96 | 0 |

Both paths gave the same four values and units. Two were zero balances. Grocery and retail accounted for two each. Neither path offered a number on the 20 missing or inconsistent cases. The relevance of the new clarifications awaits review.

Both paths previously scored [0/80](../stock-activity/README.md). We used aggregate patterns from the released set during development, so the 5% result measures progress on familiar material. **76 answerable questions remain unanswered.** The combined run recorded all 96 refusals at evidence validation. It made 99 local model calls with zero runtime errors. The next investigation should separate missing evidence about the operation, item and scope from unsupported phrasing, preserving the veto on unverified meaning.

[Aggregate scores, counts and SHA-256 receipts](released.txt) · [Reproduction](REPRODUCE.md) · [Artifact checksums](sha256.txt). Released input SHA-256 `0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199`. Raw evaluator files stay outside Git.

## Author exercises

| Group | App exact | Combined exact | Required refusals |
| --- | ---: | ---: | ---: |
| [New movements](examples.tsv) | 16/16 | 16/16 | 12/12 |
| [Headings and context](context.tsv) | 8/8 | 4/8 | 8/8 |
| [Prior movements](../stock-activity/examples.tsv) | 16/16 | 14/16 | 8/8 |
| [Prior variations](../stock-activity/transfer.tsv) | 8/8 | 6/8 | 4/4 |
| [Written after code lock](later.tsv) | 6/12 | Unrun | 8/8 app |

The first four groups measure fit to developer exercises. Both paths withheld numbers on every required refusal in those groups. Expected values use one opening amount, the corrected amount where applicable, and only distinct additions and removals. Sales percentages use the stated opening batch. A question mark in the expected field means the interpretation is unsafe or underspecified.

The [app](author-app.jsonl) got 48/48 answerable cases. [Combined](both.jsonl) got 40/48. The model check withheld B01, B02, B04 and B08 on the new context set. All four involve corrections. On the previous 36 examples, the combined path gained M15, M16, U01, U04 and U07, but **lost M07, M08, U06 and U08** compared with the [previous predictions](../stock-activity/both.jsonl). A staff issue, replenishment, zero balance and corrected sale now need review. The veto stays in place. X03 and X08 were unsupported by the app. All 32 required refusals are scored only for withholding a number.

The later app check missed L01, L02, L07, L09, L10 and L12. Even a short intervening word during a correction, a fractional description or a different way of describing a shift can still block an answer. These exercises share an author with the code. Use a new independent set before drawing conclusions about other workers.

## Safety and compatibility checks

- [Checks log](checks.txt) includes 63 Swift tests, six practice tests, app and runner type checks, adversarial JSON, model disagreement and control tests. The 11,520 movement proposals yielded six exact results and the 4,096 package decisions yielded four. The rest were refused. These are controlled label checks.
- [Generated variations](contrasts.py) produced [540 decisions on 516 distinct texts](contrasts.log), with 72 exact and 468 withheld. A separate 90-case contrast replay produced 30 exact and 60 withheld.
- The 81 earlier app decisions stayed identical, including known misses packaging1 and conversation4. The original 13 safety checks gave 10 clarifications and three correct controls. The 50 independent review probes gave 14 exact, 35 clarifications and one unsupported. The simulator gave 70 exact and 30 withheld.
- The [24 prior shelf decisions](earlier.jsonl) were unchanged in combined mode, with 14 computed and ten clarifications. The two public model runs made 80 and 24 calls with no model errors. [Verify the results](verify.py) against the [exercise manifest](both.jsonl.manifest.json) and [shelf manifest](earlier.jsonl.manifest.json).
- The earlier 120,888-proposal enumeration and live Apple Foundation Models inference were not run for this revision. No release, deployment or real inventory access. [Review the remaining risks](HANDOFF.md) before considering rollout.
