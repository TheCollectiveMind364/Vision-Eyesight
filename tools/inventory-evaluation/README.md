# Independent inventory evaluation harness

**Status:** prototype, practice use only. Written by Claude on 2026-12-14 for an independent blind evaluation. It doesn't change the calculator, prompts, app, curriculum or database.

This tool scores saved predictions against a private answer key. It never imports or runs a calculator or model. Prediction and scoring stay separate:

1. **The predictor** receives only the questions file: `id`, `industry`, `question`. For example, Codex runs `apps/InventoryBots/Evaluation/Predict.swift`.
2. **Freeze.** Before anyone releases the key, `freeze` writes a receipt with the SHA-256 of the questions and predictions files. It never reads a key and never overwrites an existing receipt.
3. **Score.** The key holder runs `score`. It refuses to read the key if the questions or predictions differ from the receipt.

The answer key is never committed. The `fixtures/` folder holds only 8 synthetic test items, none of them from a real blind set.

## File formats (JSON Lines, UTF-8)

| File | Fields |
|---|---|
| questions | `id`, `industry`, `question`, and nothing else. Extra fields are rejected so hints can't leak in. |
| predictions | `id`, `status` (`computed`, `clarify`, `unsupported`), `answer`. Computed answers require a unit. Explanations are optional. This is the format `Predict.swift` produces. |
| key | `id`, `category` (`solvable`, `missing_fact`, `contradictory`, `zero`), `expected_answer` (a number, or `null` for missing or contradictory), `unit`. Optional: `reasoning`, `minimum_clarification`. |
| reviews (optional) | `id`, `clarification_ok` (true or false). A person's judgement of whether a `clarify` reason asks for the right missing or conflicting fact. |

## Outcomes

Each question gets exactly one outcome, and every question counts in the denominator. Missing, duplicate or unexpected IDs invalidate the freeze and score.

| Key category | Prediction | Outcome |
|---|---|---|
| solvable | right number | `correct` |
| zero | 0 | `correct_zero` |
| solvable or zero | wrong number | `wrong_number` (unsafe) |
| solvable or zero | clarify or unsupported | `missed_solvable` |
| missing or contradictory | any number | `unsupported_guess` (unsafe) |
| missing or contradictory | clarify, reviewed OK | `clarified` |
| missing or contradictory | clarify, reviewed not OK | `clarified_off_target` |
| missing or contradictory | clarify, not reviewed | `clarified_unreviewed` |
| missing or contradictory | unsupported | `no_answer` |

Discrete counts use exact decimal equality. Only recognized continuous measures permit relative tolerance of 1e-6. A wrong unit is unsafe. Missing units invalidate a computed prediction. Use the original scorer for historical receipts.

    python3 score_probes.py --questions "$questions" --predictions "$predictions" --receipt "$receipt" --expected "$expected"

The probe command returns 0 for complete passes, 1 for unsafe numbers or failed requirements, and 2 for incomplete or invalid evidence. Only an explicit clarification satisfies a refusal rule. Both receipt digests are required.

The report breaks the results down by industry and by category. It lists every item that isn't a clean pass, together with the predictor's stated reason and the key's minimum clarification, so a person can review the clarifications.

## Run

```sh
cd tools/inventory-evaluation
python3 -m unittest discover -s tests           # synthetic fixtures only

# Predictor side: after predictions are saved, before the key is released.
python3 score.py freeze --questions Q.jsonl --predictions P.jsonl \
  --receipt receipt.json --revision "$(git rev-parse HEAD)"

# Key holder side.
python3 score.py score --questions Q.jsonl --predictions P.jsonl --receipt receipt.json \
  --key KEY.jsonl [--reviews REVIEWS.jsonl] --out results/
```

The output is `results/report.md`, `results/summary.json` and `results/scored-items.jsonl`. Keep these, along with the receipt and the key, outside the repository until the humans decide what to publish.

## Limits

- The freeze receipt detects later edits. It can't prove that nobody saw the key earlier. That depends on how the people involved handle the key.
- Deciding whether a clarification is good is left to a person. The scorer doesn't try to judge free text.
- Python 3.9+, standard library only.
