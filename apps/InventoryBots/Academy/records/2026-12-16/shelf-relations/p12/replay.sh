#!/bin/bash
set -euo pipefail
r="$1"
ln -s "$(cd ../../../device-models && pwd)" "$r/device-models"
for version in a14c893 a2484e4; do
    echo "$(git rev-parse "$version")"
    candidate="$r/$version/apps/InventoryBots"
    mkdir -p "$candidate/App/Core" "$candidate/Evaluation/V2"
    for path in App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device}.swift; do
        git show "$version:apps/InventoryBots/$path" > "$candidate/$path"
    done
    (cd "$candidate"; bash "$r/labels.sh" "$r/server-$version" "$r/input.txt")
done
