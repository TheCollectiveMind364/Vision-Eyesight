#!/bin/bash
# Run from apps/InventoryBots at the revision in the dated record.
set -euo pipefail
umask 077
out=$1
bundles=$2
rev=$(git rev-parse HEAD)
test "$rev" = "$3"
test -z "$(git status --porcelain)"
record=Academy/records/2026-12-16/spoken-pilot
prior=Academy/records/2026-12-16/relationship-agreement
lock=Academy/records/2026-12-16/stock-relationships/lock.sh
probes="$bundles/safety-probes/probes-and-controls.jsonl"
test "$(shasum -a 256 "$probes"|cut -d' ' -f1)" = c5e3e8665902eb2c0fb2ef271a033d88465c3505dca3fc087f005ad002deabc8
mkdir "$out"
date -u '+%FT%TZ'
echo "$rev"
swiftc --version
export CLANG_MODULE_CACHE_PATH="$out/cache"
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device}.swift)
spoken=(Evaluation/Spoken/{Readback,SpokenModel}.swift)
swiftc -j 1 -parse-as-library "${src[@]}" "${spoken[@]}" "$record/Checks.swift" -o "$out/check"
"$out/check" "$record/trial.tsv" "$record/readings.tsv"
swiftc -j 1 -parse-as-library "${src[@]}" "${spoken[@]}" Evaluation/Spoken/Trial.swift -o "$out/spoken"
swiftc -j 1 -parse-as-library "${src[@]}" Academy/Student.swift -o "$out/student"
# Use the same pinned local server, worker limits, model SHA and clean-tree
# checks as the earlier record. Only replace the code revision and batches.
sed -e "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$rev/" -e '/^"\$out\/run"/,$d' "$lock" > "$out/cpu.sh"
cat >> "$out/cpu.sh" <<'CPU'
echo "$VISION_RUNTIME $VISION_HARDWARE $VISION_WEIGHTS_SHA"
for name in trial follow; do
    echo "$name $(date -u +%FT%TZ)"
    cut -f5 "$2/$name.tsv" | "$3/student" > "$out/$name-app.jsonl"
    cut -f5 "$2/$name.tsv" | "$3/spoken" > "$out/$name.jsonl"
    shasum -a 256 "$2/$name.tsv" "$out/$name.jsonl"
done
echo "probes $(date -u +%FT%TZ)"
"$out/run" both "$4" "$out/probes.jsonl" "$revision" 0 Evaluation/INTERPRETATION_V2.md
CPU
bash "$out/cpu.sh" "$out/cpu" "$record" "$out" "$probes"
bash "$prior/probes.sh" "$out" "$bundles"
python3 -B "$record/grade.py" "$record" "$out/cpu"
date -u '+%FT%TZ'
