#!/bin/bash
set -euo pipefail
umask 077
test "$(git rev-parse HEAD)" = 595f3147523195af4cdc7f1335c859cbf76109ec
out=$1
bundles=$2
old=Academy/records/2026-12-16
e=$old/relationship-agreement
prior=$old/spoken-pilot
d=Academy/records/2026-12-17/quantity-evidence
mkdir "$out"
export CLANG_MODULE_CACHE_PATH="$out/cache"
date -u '+%FT%TZ'
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device}.swift)
spoken=(Evaluation/Spoken/{Readback,SpokenModel}.swift)
build() { swiftc -j 1 -parse-as-library "${src[@]}" "$@"; }
build "$d/FormChecks.swift" -o "$out/form"
"$out/form" "$old/stock-relationships/questions.tsv" "$e"/{fresh,later}.tsv "$d/questions.tsv"
build "$e/DomainChecks.swift" -o "$out/contracts"
"$out/contracts" "$old/stock-relationships/questions.tsv" "$e/fresh.tsv" "$d/questions.tsv"
build "${spoken[@]}" "$d/Bindings.swift" -o "$out/bindings"
"$out/bindings"
build "${spoken[@]}" "$prior/Checks.swift" -o "$out/spoken-checks"
"$out/spoken-checks" "$prior/trial.tsv" "$prior/readings.tsv"
build "${spoken[@]}" "$prior/Reach.swift" -o "$out/reach"
q="$bundles/independent-evaluation-dec16/questions.jsonl"
probes="$bundles/safety-probes/probes-and-controls.jsonl"
test "$(shasum -a 256 "$q"|cut -d' ' -f1)" = 0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199
test "$(shasum -a 256 "$probes"|cut -d' ' -f1)" = c5e3e8665902eb2c0fb2ef271a033d88465c3505dca3fc087f005ad002deabc8
"$out/reach" 100 < "$q"
"$out/reach" 13 < "$probes"
build "${spoken[@]}" Evaluation/Spoken/Trial.swift -o "$out/spoken"
bash "$e/verify.sh" "$out/standard" "$bundles"
date -u '+%FT%TZ'
