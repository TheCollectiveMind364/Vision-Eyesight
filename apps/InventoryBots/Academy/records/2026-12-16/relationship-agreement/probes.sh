#!/bin/bash
set -euo pipefail
s=../../tools/inventory-evaluation
q="$2/safety-probes/probes-and-controls.jsonl"
expected="$2/safety-probes/expected-behaviour.jsonl"
test "$(shasum -a 256 "$expected"|cut -d' ' -f1)" = 643bf2b4dbb8c631a759c281487d5162f976cd4302e5d7d4b8c43c7d16762908
p=$1/cpu/probes.jsonl
receipt=$1/probes-receipt.json
python3 -B "$s/score.py" freeze --questions "$q" --predictions "$p" --receipt "$receipt" --revision "$(git rev-parse HEAD)"
python3 -B "$s/score_probes.py" --questions "$q" --predictions "$p" --receipt "$receipt" --expected "$expected"
