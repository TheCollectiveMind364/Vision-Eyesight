# Reproduce the public exercises · December 16, 2026 MST

Work from apps/InventoryBots with Apple Swift 6.4.2, Python 3.9.6 and the arm64 macOS environment recorded in the manifest. Copy this record outside the checkout first and point record at the copy. Use a fresh temporary directory per revision. Do not use private evaluation files. The two shelf sets are public synthetic development exercises.

## Clean revision 26edf5c5e4bd9430c1c6ef224d29b1cd5031fc9c

~~~sh
set -e -o pipefail
tmp=$(mktemp -d)
d=Academy/records/2026-12-16/open-shelf
r=Academy/records/2026-12-15
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = 26edf5c5e4bd9430c1c6ef224d29b1cd5031fc9c
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift "$r/fresh/Chat.swift" -o "$tmp/chat"
cut -f4 "$d/cases.tsv" > "$tmp/first.txt"
tail -n +2 "$d/transfer/questions.tsv" | cut -f2 > "$tmp/second.txt"
awk '{print;print ""}' "$tmp/first.txt" | "$tmp/chat" > "$tmp/app.jsonl"
python3 -B "$d/score.py" "$tmp/app.jsonl"
mkdir "$tmp/transfer"
cp "$r/shift-holdout/score.py" "$d/transfer/questions.tsv" "$tmp/transfer/"
awk '{print;print ""}' "$tmp/second.txt" | "$tmp/chat" > "$tmp/transfer/predictions.jsonl"
python3 -B "$tmp/transfer/score.py"
{ sed -n '3p' "$tmp/first.txt"; echo 'The other two are full.'; echo ''; echo 'The other two are full.'; } | "$tmp/chat" > "$tmp/reply.jsonl"
python3 -B "$d/variants.py" "$tmp/chat"
python3 -B "$record/contrasts.py" "$tmp/chat"
python3 -B Academy/simulate_shelves.py "$tmp/sim" --seed 1217
python3 -B "$r/natural/replay.py" "$tmp/replay" "/Applications/Collective vision/safety-probes"
python3 -B - "$r/shelf-prep/final/results.json" "$tmp/replay/results.json" <<'PY'
import json,sys
a,b=(json.load(open(p))['results'] for p in sys.argv[1:])
if a!=b: raise ValueError("Regression difference")
PY
python3 -B Academy/test_practice.py
swift test -j 1 --disable-sandbox
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
swiftc -parse-as-library -typecheck App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device,Local,Run}.swift
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift Academy/Student.swift -o "$tmp/student"
python3 -B "$record/probes.py" "/Applications/Collective vision/independent-evaluation-dec16/probes-pr177" "$tmp/student"
~~~

The replay checks the original safety file hashes. The reviewer probe comparison requires the separate public 50-item review files. It checks status, value and unit against the reviewer output. The reviewer explicitly corrected p50 to 21. p23 withheld a number through unsupported. Initially I counted only explicit clarifications, so the comparison stopped at p23. The utility reports these statuses separately.

## Local Qwen

~~~sh
python3 -B "$d/score.py" questions > "$tmp/questions.jsonl"
python3 -B "$d/compare.py" transfer > "$tmp/transfer-input.jsonl"
cat "$tmp/questions.jsonl" "$tmp/transfer-input.jsonl" > "$tmp/combined-input.jsonl"
bash Evaluation/V2/cpu-run.sh ../../../device-models/qwen2.5-3b.gguf "$tmp/combined-input.jsonl" "$tmp/qwen" 0 both
python3 -B "$record/verify.py" "$tmp/qwen"
~~~

The checker reads archived app responses from its own directory. Supplying a directory changes only the combined file location. Verify the original records without inference with the following commands.

~~~sh
python3 -B "$record/verify.py"
(cd "$record" && shasum -a 256 -c sha256.txt)
~~~

[Role diagnostics](labels.txt) were exploratory snapshots on the Mac before the full run. The partial and failed drafts are retained as transcripts. Only the last version was retained in source. To inspect the final prompt on the original six misses, use the following optional local diagnostic. It prints predicted labels without accepting or calculating an answer. Keep this helper away from unreleased sets.

~~~sh
cp "$record/Labels.swift" "$tmp/"
{ sed -n '3p;9p' "$tmp/first.txt"; sed -n '3p;4p;7p;8p' "$tmp/second.txt"; } > "$tmp/misses.txt"
bash "$record/labels.sh" "$tmp/labels" "$tmp/misses.txt"
~~~

For the worker policy checks see [WORKER.md](WORKER.md). All runs use temporary storage. No hosted credentials, customer data, model downloads or deployments are required.
