set -e -o pipefail
tmp=$1
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift)
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Checks.swift -o "$tmp/check"
"$tmp/check" > "$tmp/check.log" 2>&1 || { head -3 "$tmp/check.log"; exit 1; }
tail -2 "$tmp/check.log"
