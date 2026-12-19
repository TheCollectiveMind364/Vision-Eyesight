#!/bin/bash
set -euo pipefail
dir=$1
run=$2
test "$(git rev-parse HEAD)" = f2fcb7881beaaf630debb91265ccd80853aef3b9
test -z "$(git status --porcelain)"
d=Academy/records/2026-12-16/relationship-agreement
h=Academy/records/2026-12-16/stock-relationships
sed -e "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$(git rev-parse HEAD)/" -e '/^swiftc /d' -e '/^"\$out\/run"/,$d' "$h/lock.sh" > "$run/follow-up.sh"
echo '"$2/cpu/run" both "$3/later.jsonl" "$out/later.jsonl" "$revision" 0 Evaluation/INTERPRETATION_V2.md' >> "$run/follow-up.sh"
bash "$run/follow-up.sh" "$run/later" "$run" "$dir"
python3 -B "$d/score.py" "$dir/later.tsv" "$run/later/later.jsonl"
