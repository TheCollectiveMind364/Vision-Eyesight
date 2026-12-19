# Inventory evaluation score receipt

This optional local wrapper sits beside the independent scorer from [PR #132](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/132). It does not run predictions, change scoring, or touch the calculator. Use a trusted, pinned copy of `score.py` and keep the inputs and output outside Git. The output includes the answers; do not publish it without authorization.

1. Freeze each run before opening the answer key, using the scorer's existing `freeze` command and that run's actual predictor revision. Keep the existing receipt; never recreate it after seeing the key.
2. After the key is released, run:

```sh
python3 tools/inventory-eval-audit/score_with_provenance.py \
  --scorer /path/to/pinned/score.py --mode both \
  --questions questions.jsonl --predictions predictions.jsonl \
  --receipt freeze.json --manifest predictions.jsonl.manifest.json \
  --key key.jsonl --reviews reviews.jsonl --out new-private-results
```

For the old standalone calculator use `--mode legacy` and omit `--manifest`. Omit `--reviews` to leave clarification judgments unreviewed. Pass `--key-sha256` with the previously recorded key hash if available. Use a new directory each time.

The wrapper checks the predictor revision and mode against the runner manifest and checks input hashes against the freeze. The output `provenance.json` records each input and output hash, including the optional human review file. The same frozen predictions can legitimately score differently with different reviews; preserve each review file and keep separate scored results. Compare runs against the same questions, key, scorer and clarification rubric; reviews are specific to each run's answers. Report wrong numbers and units, missed solvable cases, and useful clarifications separately. A receipt does not prove that the key was kept blind or that the predictor revision claimed by an operator is genuine.
