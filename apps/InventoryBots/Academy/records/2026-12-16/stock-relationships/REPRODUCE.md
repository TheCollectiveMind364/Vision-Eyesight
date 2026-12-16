# How to replay the December 16 stock relationship checks

Use Bash, Python 3.9.6, Apple Swift 6.4.2, macOS arm64. Copy this record and its sibling records outside the checkout. Use a clean checkout at [380f7aa](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/380f7aac2a08fb349d97c770223f1bba2be2b4a1) and start in apps/InventoryBots. Set record to the absolute path of that copy of stock-relationships. Set bundles to the local parent directory containing safety-probes and independent-evaluation-dec16. Keep outputs outside the checkout. No installation, cloud account or hosted database required.

## Archived outputs and deterministic checks

~~~bash
set -euo pipefail
rev=$(git rev-parse HEAD)
test "$rev" = 380f7aac2a08fb349d97c770223f1bba2be2b4a1
test -z "$(git status --porcelain)"
tmp=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
(cd "$record" && shasum -a 256 -c sha256.txt)
python3 -B "$record/verify.py"
bash "$record/checks.sh" "$tmp"
bash "$record/rerun.sh" "$tmp" "$bundles"
cut -f5 "$record/questions.tsv" | "$tmp/student" > "$tmp/author-app.jsonl"
cut -f5 "$record/shelf.tsv" | "$tmp/student" > "$tmp/shelf.jsonl"
python3 -B "$record/grade.py" "$tmp/author-app.jsonl"
python3 -B "$record/contrast.py" "$tmp/student"
~~~

The checked-in [replay script](rerun.sh) includes the 50 independent public probes and the 13 original controls/probes. It requires the reviewer bundles in their original local paths. Without them run the remaining commands separately, omitting the two external probe commands and the comparison that requires the 13. Do not replace missing probes. Swift JSON key order can vary. Compare decoded fields. A baseline build uses [45e750e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/45e750e46e014511565e8d0859bff580e31a1f80) and only the student compile line from the replay script followed by the questions.tsv command, in its own folder.

## Local model

Use the existing pinned Qwen2.5 3B file and local llama-server paths in [lock.sh](lock.sh). The script requires a clean revision and checks weights before starting a loopback-only process with four CPU threads and one slot. Run index 0, seed 42, temperature 0. The launcher runs the two synthetic groups in order. The original second input was the developer set. The launcher calls the second file earlier.jsonl, which we archive as combined.jsonl.

~~~bash
python3 -B "$record/grade.py" > "$tmp/dev-input.jsonl"
~~~

With authorized local access to the released synthetic material, set q to the released questions, key to the released key. Verify both SHA-256 values as below. Keep all raw released materials and their outputs out of Git. Use fresh destinations. The app adapter also writes a student-raw.jsonl beside its executable. It will not overwrite an earlier run.

~~~bash
test "$(shasum -a 256 "$q" | cut -d' ' -f1)" = 0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199
test "$(shasum -a 256 "$key" | cut -d' ' -f1)" = 6dff57d910e9c0a0ef35bcb2cc0c7eb1235257ff59489385dbc4c938b252d140
out="$tmp/released"
mkdir "$out"
base=Academy/records/2026-12-16
python3 -B "$base/stock-activity/freeze-app.py" "$q" "$tmp/student" "$out" "$rev"
bash "$record/lock.sh" "$tmp/cpu" "$q" "$tmp/dev-input.jsonl"
cp "$tmp/cpu/both.jsonl" "$tmp/cpu/both.jsonl.manifest.json" "$out/"
cp "$tmp/cpu/earlier.jsonl" "$tmp/combined.jsonl"
cp "$tmp/cpu/earlier.jsonl.manifest.json" "$tmp/combined.jsonl.manifest.json"
python3 -B "$record/verify.py" "$tmp"
sc=../../tools/inventory-evaluation/score.py
for mode in app both; do
  python3 -B "$sc" freeze --questions "$q" --predictions "$out/$mode.jsonl" --receipt "$out/$mode-receipt.json" --revision "$rev"
  python3 -B "$sc" score --questions "$q" --predictions "$out/$mode.jsonl" --receipt "$out/$mode-receipt.json" --key "$key" --out "$out/$mode-report"
done
python3 -B "$base/spoken-counts/review_metrics.py" "$out" app both
~~~

For the developer set alone, use the first input command in lock.sh with dev-input.jsonl and omit the second command. This starts a fresh server. Record runtime differences and inspect any changes. For the initial evaluation use a fresh checkout at [a8dee8e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a8dee8e1fbb687af67979f0fe1b76f41768ad09e), a separate temporary copy of the launcher pinned to that revision, and only the first input command with the released set. Receipt and manifest timestamps can vary. The original aggregate hashes are preserved in [first-regression.txt](first-regression.txt).

To reproduce [the comparison](compare.txt), set previous to the archived local 0ae2014 released output folder described in [spoken counts](../spoken-counts/REPRODUCE.md). With the authorized evaluator files present, run `python3 -B "$record/compare.py" "$q" "$previous" "$out"`. This checks complete unique coverage, tests for changed values or units and prints aggregate changes. The signal buckets are documented in [compare.py](compare.py). They are not ground-truth categories.
