#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
swiftc -parse-as-library ../../apps/InventoryBots/App/Core/InventoryMath.swift \
  ../../apps/collective-vision-ios/CollectiveVision/Count/PhysicalInstanceTracker.swift \
  CompanyLab.swift ShelfEvidence.swift ShelfChecks.swift StockQuestions.swift StockChecks.swift Demo.swift -o "$tmp/demo"
"$tmp/demo"
