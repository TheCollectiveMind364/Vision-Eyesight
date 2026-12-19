# Reproduce the stock activity checks · 2026-12-16 MST

Use an external copy of this record and its sibling directories from the same PR. Set `record` to the absolute path of that copy of stock-activity. Use a clean checkout of the [tested code](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/112b6d56a6b59571b0c708e02dd154ccc3083184) and run from apps/InventoryBots in Bash. The record itself is a later documentation commit. No remote service, model download, business data or key is needed for the public checks. The optional CPU step expects the already installed llama-server and weights paths in [public.sh](public.sh). Its local server listens on loopback with one slot and four threads, then exits. Use a trusted single-user machine. One compile job at a time.

~~~bash
set -euo pipefail
test "$(git rev-parse HEAD)" = 112b6d56a6b59571b0c708e02dd154ccc3083184
tmp=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
d=Academy/records/2026-12-16/open-shelf
o=Academy/records/2026-12-16/shelf-relations
(cd "$record" && shasum -a 256 -c sha256.txt)
python3 -B "$record/verify.py"
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift)
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Checks.swift -o "$tmp/check"
"$tmp/check"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$record/ActivityRoles.swift" -o "$tmp/roles"
"$tmp/roles"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$o/after/RoleCheck.swift" -o "$tmp/shelf-roles"
"$tmp/shelf-roles" < "$o/after/pair-input.jsonl"
swiftc -j 1 -parse-as-library "${src[@]}" "$record/Inspect.swift" -o "$tmp/inspect2"
"$tmp/inspect2" < "$record/examples.tsv" | sed -E 's/ +$//' > "$tmp/after.log"
diff "$record/after.log" "$tmp/after.log"
swiftc -j 1 -parse-as-library "${src[@]}" Academy/Student.swift -o "$tmp/student"
cut -f5 "$record/examples.tsv" "$record/transfer.tsv" | "$tmp/student" > "$tmp/local-answers.jsonl"
python3 -B "$record/input.py" > "$tmp/public.jsonl"
python3 -B "$record/audit.py" "$tmp/public.jsonl"
python3 -B "$d/score.py" questions > "$tmp/earlier.jsonl"
python3 -B "$d/compare.py" transfer >> "$tmp/earlier.jsonl"
bash "$record/public.sh" "$tmp/live" "$tmp/public.jsonl" "$tmp/earlier.jsonl"
cp "$tmp/local-answers.jsonl" "$tmp/live/"
python3 -B "$record/verify.py" "$tmp/live"
~~~

The first comparison used the same Inspect.swift on fd474cdc8d7482e74e659b37a052d9103d577996 with executable name `inspect`. It prints the terminal stage, the legacy explanation and a truncated Swift verdict. Compare stages and values independently of the binary name. The provisional label exploration used the earlier [label script](../shelf-relations/labels.sh) and [Labels.swift](Labels.swift) before the prompt update. It describes an intermediate result only.

Follow the [previous app replay](../shelf-relations/REPRODUCE.md) at the tested revision in a fresh temporary folder for the 81 comparisons, variants, earlier 24 shelves, 90 contrasts, 50 reviewer probes, seeded simulation, package tests, practice tests and both Swift type checks. Use the app section only and set its record variable to shelf-relations. The particular safety and reviewer inputs used there stay outside Git. The public label sweeps above use synthetic examples only.

## Released regression

Only a reviewer who already has the released files should do this. Keep them outside Git, use a fresh output folder and never overwrite the original freeze. This is a post-release replay. Keep the input and key away from training, prompts, demonstrations and repository fixtures. Only the anonymous features from [audit.py](audit.py) and aggregate outcomes belong in the record.

The original input SHA-256 is `0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199`. Verify the released key SHA-256 is `6dff57d910e9c0a0ef35bcb2cc0c7eb1235257ff59489385dbc4c938b252d140` before scoring. Use the [same app adapter](freeze-app.py) with the current revision, a clean destination for the app outputs, and a fresh copy of the student executable. For the combined path use a new local process and only the first input command of public.sh. Set q to the question file, key to the released key and out to a new, empty folder.

~~~bash
rev=$(git rev-parse HEAD)
python3 -B "$record/freeze-app.py" "$q" "$tmp/student" "$out" "$rev"
sed '$d' "$record/public.sh" > "$tmp/once.sh"
bash "$tmp/once.sh" "$tmp/external" "$q"
cp "$tmp/external/both.jsonl" "$tmp/external/both.jsonl.manifest.json" "$out/"
sc=../../tools/inventory-evaluation/score.py
for mode in app both; do
  python3 -B "$sc" freeze --questions "$q" --predictions "$out/$mode.jsonl" --receipt "$out/$mode-receipt.json" --revision "$rev"
  python3 -B "$sc" score --questions "$q" --predictions "$out/$mode.jsonl" --receipt "$out/$mode-receipt.json" --key "$key" --out "$out/$mode-report"
done
python3 -B "$record/audit.py" "$q"
~~~

Do not carry over a prior review of clarification quality to a changed explanation. Freeze before scoring and request a new human review.

## Clarifications only

For the follow-up at 69fdd27e5af830de86e2b5b1fdec86d5780dc6d6 use the Swift check and app commands above in a new directory, omitting the CPU launcher and the two role sweeps. Use a new output folder and the app-only freeze with the new revision. Compare ordered decoded (id, status, answer, unit) tuples with the previous app predictions, then count changed explanations. In the app-only file each response must still correspond to the same question ID. Do not substitute this result for the locked combined run.
