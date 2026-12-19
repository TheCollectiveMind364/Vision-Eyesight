#!/usr/bin/env bash
# Same event schedule and accepted outcomes, both implementations. No camera.
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
swiftc -module-cache-path "$work/swift" -parse-as-library -D COUNTER_CLI ../../App/Core/RetailCode.swift ../../App/Core/ProductObservation.swift ../../App/Core/PracticeProfiles.swift ../../Tests/CameraParityTests.swift -o "$work/ios"
"$work/ios" cases.tsv > "$work/ios.txt"
android=../../../collective-vision-android/app/src/main/java/com/collective/vision/counter
kotlinc "$android/RetailCode.kt" "$android/LiveCounter.kt" "$android/PracticeProfiles.kt" "$android/CounterSessionPolicy.kt" ../../../collective-vision-android/app/src/test/java/com/collective/vision/counter/Check.kt -jvm-target 17 -d "$work/android.jar"
kotlin -classpath "$work/android.jar" com.collective.vision.counter.CheckKt cases.tsv > "$work/android.txt"
diff -u "$work/ios.txt" "$work/android.txt"
test "$(wc -l < "$work/ios.txt")" -eq "$(grep -c '^[0-9]' cases.tsv)"
test "$(wc -l < "$work/ios.txt")" -ge 466
echo "Both phone implementations passed $(grep -c '^[0-9]' cases.tsv) session events."
