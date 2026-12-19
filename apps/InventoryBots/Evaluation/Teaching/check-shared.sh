#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
export CLANG_MODULE_CACHE_PATH="$temp/cache"
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift \
    Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift \
    Evaluation/Teaching/SharedChecks.swift -o "$temp/check"
"$temp/check"
