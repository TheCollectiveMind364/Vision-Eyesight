#!/usr/bin/env bash
# Test synthetic practice profiles in disposable directories. No device access.
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/apple" "$work/android"
python3 - "$work" <<'PY'
from pathlib import Path
import sys

def code(i):
    digits = f"02{i:010d}"
    weight = sum(int(n) * (1 if k % 2 == 0 else 3) for k, n in enumerate(digits))
    return digits + str(-weight % 10)

rows = ["CounterPractice/1"] + [f"{code(i)}\tPRACTICE TEA {i}\t250 mL\tcan" for i in range(1,129)]
for platform in ["apple", "android"]:
    (Path(sys.argv[1])/platform/"practice-v1.tsv").write_bytes("\n".join(rows).encode())
PY
core=../../../../App/Core
camera=../../../../../collective-vision-android/app/src/main/java/com/collective/vision/counter
swiftc -module-cache-path "$work/cache" -parse-as-library "$core/ProductObservation.swift" "$core/PracticeProfiles.swift" Capacity.swift -o "$work/check"
"$work/check" "$work/apple"
kotlinc "$camera/LiveCounter.kt" "$camera/CounterSessionPolicy.kt" "$camera/PracticeProfiles.kt" Capacity.kt -jvm-target 17 -d "$work/check.jar"
kotlin -classpath "$work/check.jar" com.collective.vision.counter.CapacityKt "$work/android"
cmp "$work/apple/practice-v1.tsv" "$work/android/practice-v1.tsv"
echo "Identical 128-profile output in bytes"
wc -c < "$work/apple/practice-v1.tsv"
