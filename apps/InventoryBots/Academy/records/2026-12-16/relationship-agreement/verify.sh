#!/bin/bash
set -euo pipefail
out=$1
bundles=$2
record=Academy/records/2026-12-16/relationship-agreement
prior=Academy/records/2026-12-16/stock-relationships
mkdir "$out"
export CLANG_MODULE_CACHE_PATH="$out/cache"
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift)
date -u '+%FT%TZ'
git rev-parse HEAD
bash "$prior/checks.sh" "$out"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$record/DomainChecks.swift" -o "$out/domain"
"$out/domain" "$prior/questions.tsv" "$record/fresh.tsv"
swiftc -j 1 -parse-as-library "${src[@]}" Academy/Student.swift -o "$out/student"
cut -f5 "$record/fresh.tsv"|"$out/student" > "$out/app.jsonl"
python3 -B "$record/score.py" "$record/fresh.tsv" "$out/app.jsonl"
python3 -B "$prior/../shelf-relations/probes.py" "$bundles/independent-evaluation-dec16/probes-pr177" "$out/student"
python3 -B "$prior/contrast.py" "$out/student"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$prior/../shelf-relations/after/RoleCheck.swift" -o "$out/pack"
"$out/pack" < "$prior/../shelf-relations/after/pair-input.jsonl"
python3 -B Academy/test_practice.py
python3 -B Academy/test_simulate_shelves.py
swift test --disable-sandbox -j 1 > "$out/package.log" 2>&1 || { tail -12 "$out/package.log";exit 1; }
tail -1 "$out/package.log"
date -u '+%FT%TZ'
