#!/bin/bash
# Run this once from apps/InventoryBots. Never supply private or operational data.
set -euo pipefail
umask 077
out=$1
bundles=$2
rev=$(git rev-parse HEAD)
test "$rev" = "$3" && test -z "$(git status --porcelain)" || exit 1
old=Academy/records/2026-12-16
record=Academy/records/2026-12-17/quantity-evidence
prior=$old/relationship-agreement
base=$old/stock-relationships
q="$bundles/independent-evaluation-dec16/questions.jsonl"
key="$bundles/independent-evaluation-dec16/claude-score/answer-key-RELEASED.jsonl"
probes="$bundles/safety-probes/probes-and-controls.jsonl"
test "$(shasum -a 256 "$q"|cut -d' ' -f1)" = 0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199
test "$(shasum -a 256 "$key"|cut -d' ' -f1)" = 6dff57d910e9c0a0ef35bcb2cc0c7eb1235257ff59489385dbc4c938b252d140
test "$(shasum -a 256 "$probes"|cut -d' ' -f1)" = c5e3e8665902eb2c0fb2ef271a033d88465c3505dca3fc087f005ad002deabc8
mkdir "$out"
mkdir "$out/released"
date -u '+%FT%TZ'
echo "$rev"
python3 -B "$record/convert.py" "$record/questions.tsv" > "$out/focus.jsonl"
python3 -B "$base/grade.py" > "$out/prior.jsonl"
sed -e "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$rev/" -e '/^"\$out\/run"/,$d' "$base/lock.sh" > "$out/runner.sh"
cat >> "$out/runner.sh" <<'CPU'
for group in focus released probes prior; do
  case "$group" in
    focus|prior) file="$2/$group.jsonl";;
    probes) file="$3";;
    released) file="$4";;
  esac
  echo "$group $(date -u +%FT%TZ)"
  "$out/run" both "$file" "$out/$group.jsonl" "$revision" 0 Evaluation/INTERPRETATION_V2.md
  python3 - "$out/$group.jsonl.manifest.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
if d['modelErrors']!='0': raise ValueError('Inference failed')
print({k:v for k,v in d.items() if k.startswith("stage.") and v!="0"})
PY
done
CPU
bash "$out/runner.sh" "$out/cpu" "$out" "$probes" "$q"
sc=../../tools/inventory-evaluation/score.py
cp "$out/cpu/released.jsonl" "$out/released/both.jsonl"
cp "$out/cpu/released.jsonl.manifest.json" "$out/released/both.jsonl.manifest.json"
python3 -B "$sc" freeze --questions "$q" --predictions "$out/released/both.jsonl" --receipt "$out/released/both-receipt.json" --revision "$rev"
python3 -B "$sc" score --questions "$q" --predictions "$out/released/both.jsonl" --receipt "$out/released/both-receipt.json" --key "$key" --out "$out/released/both-report"
python3 -B "$old/spoken-counts/review_metrics.py" "$out/released" both
bash "$prior/probes.sh" "$out" "$bundles"
python3 -B "$prior/score.py" "$record/questions.tsv" "$record/first.jsonl" "$out/cpu/focus.jsonl"
python3 -B "$prior/score.py" "$base/questions.tsv" "$prior/development-answers.jsonl" "$out/cpu/prior.jsonl"
date -u +%FT%TZ
