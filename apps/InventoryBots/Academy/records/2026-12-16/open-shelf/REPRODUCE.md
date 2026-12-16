# Reproduce · December 16, 2026 MST

Run from apps/InventoryBots on Apple silicon with Swift 6.4.2 and Python 3.9.6. Use 5a6702e with the additional public record files available. For the pre-change result use b040538 and supply the same cases.tsv separately. Keep all outputs in a fresh temporary folder. The first two test sets run the offline app practice path. A blank line invalidates the preceding chat.

```sh
set -e -o pipefail
d=Academy/records/2026-12-16/open-shelf
r=Academy/records/2026-12-15
tmp=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift "$r/fresh/Chat.swift" -o "$tmp/chat"
cut -f4 "$d/cases.tsv" | awk '{print; print ""}' | "$tmp/chat" > "$tmp/app.jsonl"
python3 -B "$d/score.py" "$tmp/app.jsonl"
mkdir "$tmp/transfer"
cp "$r/shift-holdout/score.py" "$d/transfer/questions.tsv" "$tmp/transfer/"
tail -n +2 "$tmp/transfer/questions.tsv" | cut -f2 | awk '{print; print ""}' | "$tmp/chat" > "$tmp/transfer/predictions.jsonl"
python3 -B "$tmp/transfer/score.py"
python3 -B "$d/variants.py" "$tmp/chat"
python3 -B Academy/simulate_shelves.py "$tmp/sim" --seed 1217
python3 -B "$r/natural/replay.py" "$tmp/replay" "/Applications/Collective vision/safety-probes"
python3 -B Academy/test_practice.py
swift test -j 1 --disable-sandbox
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
swiftc -parse-as-library -typecheck App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device,Local,Run}.swift
```

Original runs used a reusable Swift module cache and the workspace sandbox. The safety replay checks both external file hashes. Compare decoded results excluding the source fingerprint. An intermediate run preceded the explicit included-container rule and more specific clarifications. Its numerical outcomes were unchanged.

For the combined run use the same clean checkout, an existing pinned GGUF and the repo's CPU runner. This needs loopback permission. Initial local socket checks were blocked by the sandbox. A network permission grant enabled the local test. No download or remote model service is needed.

```sh
python3 -B "$d/score.py" questions > "$tmp/questions.jsonl"
bash Evaluation/V2/cpu-run.sh ../../../device-models/qwen2.5-3b.gguf "$tmp/questions.jsonl" "$tmp/qwen" 0 both
python3 -B "$d/score.py" "$tmp/qwen/both.jsonl"
```

## Prompt-only comparison

Use the recorded files from this folder in a temporary directory outside the checkout. Set record to that absolute path. Use clean a8008af and 98cbc5b checkouts in succession with separate temporary directories. The archived script accepts both tested revisions. Each original run pinned its own one revision. The executable, validator sources and Qwen runtime settings are specified by model-review.sh. The runner rebuilds from the revised Device prompt. The first run already tested all unchanged validator sources. No weights, model parameters or decision rules were changed in this comparison.

```sh
tmp=$(mktemp -d)
python3 -B "$record/score.py" questions > "$tmp/questions.jsonl"
python3 -B "$record/compare.py" transfer > "$tmp/transfer-input.jsonl"
bash "$record/model-review.sh" ../../../device-models/qwen2.5-3b.gguf "$tmp/comparison"
# Verify the archived runs without new inference
python3 -B "$record/compare.py"
(cd "$record"; shasum -a 256 -c sha256.txt)
```

The transfer scorer for the offline path is unchanged from the December 15 shift-holdout folder. The CPU runner gets only question text, synthetic IDs and the grocery tag in JSONL. The second set was written before the prompt comparison but after the shelf rules. Treat both as public regression sets.
