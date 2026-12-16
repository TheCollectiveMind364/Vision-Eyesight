#!/usr/bin/env bash
# Same event schedule and accepted outcomes, both implementations. No camera.
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
swiftc -module-cache-path "$work/swift" -parse-as-library ../../App/Core/ProductObservation.swift Check.swift -o "$work/ios"
"$work/ios" cases.tsv > "$work/ios.txt"
android=../../../collective-vision-android/app/src/main/java/com/collective/vision/counter
kotlinc "$android/LiveCounter.kt" Check.kt -jvm-target 17 -d "$work/android.jar"
kotlin -classpath "$work/android.jar" com.collective.vision.counter.CheckKt cases.tsv > "$work/android.txt"
diff -u "$work/ios.txt" "$work/android.txt"
test "$(wc -l < "$work/ios.txt")" -eq "$(grep -c '^[0-9]' cases.tsv)"
test "$(wc -l < "$work/ios.txt")" -ge 65
echo "Both phone implementations passed $(grep -c '^[0-9]' cases.tsv) session events."
