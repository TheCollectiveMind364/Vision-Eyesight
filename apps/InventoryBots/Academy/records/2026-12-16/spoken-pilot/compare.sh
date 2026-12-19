#!/bin/bash
# Retest just the proposed readings. The usual predictor and the
# original safety probes were tested at the preceding frozen revision.
set -euo pipefail
umask 077
out=$1
revision=$(git rev-parse HEAD)
baseline=4028e51d7bbb6b8724c26c00436e34aea1107fa0
test "$revision" = "$2"
test -z "$(git status --porcelain)"
record=Academy/records/2026-12-16/spoken-pilot
lock=Academy/records/2026-12-16/stock-relationships/lock.sh
git diff --exit-code "$baseline" HEAD -- App Evaluation/V2 Evaluation/Spoken/{Trial,Readback}.swift \
    "$record/"{trial.tsv,follow.tsv,readings.tsv,follow-readings.tsv,grade.py} "$lock"
mkdir "$out"
date -u '+%FT%TZ'
echo "$revision"
export CLANG_MODULE_CACHE_PATH="$out/cache"
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device}.swift)
spoken=(Evaluation/Spoken/{Readback,SpokenModel}.swift)
swiftc -j 1 -parse-as-library "${src[@]}" "${spoken[@]}" "$record/Checks.swift" -o "$out/check"
"$out/check" "$record/trial.tsv" "$record/readings.tsv"
swiftc -j 1 -parse-as-library "${src[@]}" "${spoken[@]}" Evaluation/Spoken/Trial.swift -o "$out/spoken"
swiftc -j 1 -parse-as-library "${src[@]}" Academy/Student.swift -o "$out/student"
sed -e "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$revision/" -e '/^swiftc /d' -e '/^"\$out\/run"/,$d' "$lock" > "$out/cpu.sh"
cat >> "$out/cpu.sh" <<'CPU'
echo "$VISION_RUNTIME $VISION_HARDWARE $VISION_WEIGHTS_SHA"
for name in trial follow; do
    echo "$name $(date -u +%FT%TZ)"
    cut -f5 "$2/$name.tsv" | "$3/student" > "$out/$name-app.jsonl"
    cut -f5 "$2/$name.tsv" | "$3/spoken" > "$out/$name.jsonl"
    shasum -a 256 "$2/$name.tsv" "$out/$name.jsonl"
done
CPU
bash "$out/cpu.sh" "$out/cpu" "$record" "$out"
python3 -B "$record/grade.py" "$record" "$out/cpu"
date -u '+%FT%TZ'
