#!/bin/bash
# Use the binaries from verify.sh at the same commit. Serial synthetic readback.
set -euo pipefail
umask 077
out=$1
checks=$2
rev=$(git rev-parse HEAD)
base=595f3147523195af4cdc7f1335c859cbf76109ec
test "$rev" = "$base" || test "$rev" = e32393b014078e24c44d9d4ea5bdace634f18987 || test "$rev" = cbea313920afd0da42380a8cc4d4f984ac5de812 || test "$rev" = 569700447632ceba932b6115da2c9b8d46c8d17b
folder=$(cd "$(dirname "$0")" && pwd)
echo "$rev"
git diff --exit-code "$base" HEAD -- Evaluation/V2 App Evaluation/Spoken/{Readback,Trial}.swift

test "$(shasum -a 256 "$folder/later.tsv" |cut -d' ' -f1)" = c4c6f260168d176dadbe5372a38b221455305ba1f33fbdf8200ffa232c34a798
test -z "$(git status --porcelain)"
d=Academy/records/2026-12-17/quantity-evidence
old=Academy/records/2026-12-16
prior="$old/spoken-pilot"
mkdir "$out"
date -u '+%FT%TZ'
sed -e "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$rev/" -e '/^swiftc /d' -e '/^"\$out\/run"/,$d' "$old/stock-relationships/lock.sh" > "$out/local.sh"
cat >> "$out/local.sh" <<'CPU'
echo "$VISION_RUNTIME $VISION_HARDWARE $VISION_WEIGHTS_SHA"
for set in conversation questions later trial follow measures; do
    case "$set" in
        conversation|questions) file="$2/$set.tsv";;
        measures) test -f "$2/measures.tsv" || continue; file="$2/measures.tsv";;
        later) file="$5/later.tsv";;
        trial|follow) file="$3/$set.tsv";;
    esac
    echo "$set $(date -u +%FT%TZ)"
    cut -f5 "$file" | "$4/standard/student" > "$out/$set-app.jsonl"
    cut -f5 "$file" | "$4/spoken" > "$out/$set.jsonl"
    shasum -a 256 "$file" "$out/$set.jsonl"
done
CPU
bash "$out/local.sh" "$out/cpu" "$d" "$prior" "$checks" "$folder"
python3 -B "$folder/grade_readbacks.py" "$folder" "$out/cpu"
python3 -B "$folder/later_grade.py" "$folder" "$out/cpu"
python3 -B "$prior/grade.py" "$prior" "$out/cpu"
date -u '+%FT%TZ'
if test -f "$d/measures.tsv"; then
    python3 -B "$folder/measurement_grade.py" "$d" "$out/cpu"
fi
