#!/bin/bash
set -euo pipefail
dir=$1
out="$dir/released"
bundles=$2
q="$bundles/independent-evaluation-dec16/questions.jsonl"
key="$bundles/independent-evaluation-dec16/claude-score/answer-key-RELEASED.jsonl"
rev=$(git rev-parse HEAD)
test "$rev" = f2fcb7881beaaf630debb91265ccd80853aef3b9
test "$(shasum -a 256 "$key"|cut -d' ' -f1)" = 6dff57d910e9c0a0ef35bcb2cc0c7eb1235257ff59489385dbc4c938b252d140
umask 077
sc=../../tools/inventory-evaluation/score.py
mkdir "$dir/app"
cp "$3/student" "$dir/app/"
base=Academy/records/2026-12-16
python3 -B "$base/stock-activity/freeze-app.py" "$q" "$dir/app/student" "$out" "$rev"
python3 -B "$sc" freeze --questions "$q" --predictions "$out/app.jsonl" --receipt "$out/app-receipt.json" --revision "$rev"
python3 -B "$sc" score --questions "$q" --predictions "$out/app.jsonl" --receipt "$out/app-receipt.json" --key "$key" --out "$out/app-report"
python3 -B "$base/spoken-counts/review_metrics.py" "$out" app
