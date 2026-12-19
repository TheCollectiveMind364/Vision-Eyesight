#!/bin/bash
# Run in apps/InventoryBots on the frozen revision with this record as $1.
set -euo pipefail
sourceDir=$1
out=$2
q="$3/independent-evaluation-dec16/questions.jsonl"
probes="$3/safety-probes/probes-and-controls.jsonl"
test "$(shasum -a 256 "$q" | cut -d' ' -f1)" = 0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199
test "$(shasum -a 256 "$probes" | cut -d' ' -f1)" = c5e3e8665902eb2c0fb2ef271a033d88465c3505dca3fc087f005ad002deabc8
test "$(git rev-parse HEAD)" = 4028e51d7bbb6b8724c26c00436e34aea1107fa0
mkdir "$out"
export CLANG_MODULE_CACHE_PATH="$out/cache"
date -u '+%FT%TZ'
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift \
    Evaluation/Spoken/Readback.swift "$sourceDir/Reach.swift" -o "$out/reach"
"$out/reach" 100 < "$q"
"$out/reach" 13 < "$probes"
date -u '+%FT%TZ'
