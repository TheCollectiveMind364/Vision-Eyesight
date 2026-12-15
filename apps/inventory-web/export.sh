#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dir=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$dir/cache"
swiftc -parse-as-library ../InventoryBots/App/Core/{InventoryGuide,IndustryLessons,InventoryCurriculum,ExtendedCurriculum}.swift export.swift -o "$dir/export"
"$dir/export" > "$dir/catalog.json"
cp "$dir/catalog.json" public/catalog.json
swiftc -parse-as-library ../InventoryBots/App/Core/{InventoryMath,InventorySolver}.swift ../InventoryBots/Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift ../InventoryBots/Evaluation/Teaching/CounterLesson.swift -o "$dir/lesson"
"$dir/lesson" --check
"$dir/lesson" --questions > "$dir/counter.jsonl"
cp "$dir/counter.jsonl" public/counter.jsonl
