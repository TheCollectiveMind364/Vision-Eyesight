#!/usr/bin/env bash
# Run the original sources in a disposable directory with just the new front: test input format.
set -euo pipefail
record=$(cd "$(dirname "$0")" && pwd)
cd "$(git rev-parse --show-toplevel)"
base=3b45ff4c4eecef9fc67426b72b029e4f9e8c16b2
app=a451a9dc58679869065a5ad13d8f6f7fa6a8904d
work=$(mktemp -d)
ios=apps/InventoryBots
android=apps/collective-vision-android/app/src
core=$android/main/java/com/collective/vision/counter
session=$ios/Evaluation/CameraParity
runners=("$ios/Tests/CameraParityTests.swift" "$android/test/java/com/collective/vision/counter/Check.kt")
git archive "$base" "$ios"/App/Core/{ProductObservation,PracticeProfiles}.swift \
  "$session"/{cases.tsv,check.sh} "$core"/{LiveCounter,PracticeProfiles,CounterSessionPolicy}.kt "${runners[@]}" | tar -x -C "$work"
for path in "${runners[@]}"; do
  git diff "$base" "$app" -- "$path" | awk '/^@@/ { n++ } n<=1' > "$work/change.diff"
  (cd "$work" && git apply change.diff)
done
cat "$record/before.tsv" >> "$work/$session/cases.tsv"
cd "$work/$session"
bash check.sh
