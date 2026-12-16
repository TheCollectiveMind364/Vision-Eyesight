#!/bin/bash
set -euo pipefail
tmp=$1
bundles=$2
base=Academy/records/2026-12-16
prev=$base/spoken-counts
a=$base/stock-activity
o=$base/shelf-relations
export CLANG_MODULE_CACHE_PATH=$tmp/cache
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift)
echo "$(git rev-parse HEAD) $(date -u '+%FT%TZ')"
swiftc --version
python3 --version
swiftc -j 1 -parse-as-library "${src[@]}" Academy/Student.swift -o "$tmp/student"
cut -f5 "$prev/examples.tsv" "$prev/context.tsv" "$a/examples.tsv" "$a/transfer.tsv" | "$tmp/student" > "$tmp/previous.jsonl"
cut -f5 "$prev/later.tsv" | "$tmp/student" > "$tmp/later.jsonl"
python3 -B "$prev/filter.py" "$a" "$tmp/previous.jsonl"
python3 -B "$prev/contrasts.py" "$tmp/student"
python3 -B "$o/probes.py" "$bundles/independent-evaluation-dec16/probes-pr177" "$tmp/student"
python3 -B Academy/test_practice.py
swift test -j 1 --disable-sandbox > "$tmp/package.log" 2>&1 || { tail -12 "$tmp/package.log"; exit 1; }
tail -1 "$tmp/package.log"
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
swiftc -parse-as-library -typecheck "${src[@]}" Evaluation/V2/{Device,Local,Run}.swift
echo "Both type checks passed"
r=Academy/records/2026-12-15
record=$o
d=$base/open-shelf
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
python3 -B "$r/natural/replay.py" "$tmp/replay" "$bundles/safety-probes"
python3 -B - "$r/shelf-prep/final/results.json" "$tmp/replay/results.json" <<'PY'
import json,sys
a,b=(json.load(open(p))['results'] for p in sys.argv[1:])
if a!=b: raise ValueError("Regression difference")
PY
echo "Previous 81 decisions unchanged"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$a/ActivityRoles.swift" -o "$tmp/roles"
"$tmp/roles"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$o/after/RoleCheck.swift" -o "$tmp/pack-roles"
"$tmp/pack-roles" < "$o/after/pair-input.jsonl"
date -u '+%FT%TZ'
