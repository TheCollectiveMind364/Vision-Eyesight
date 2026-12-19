# Reproduce the local checks

December 17, 2026 Mountain time · Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177)

Run from apps/InventoryBots in clean checkouts of the named commits on macOS with Swift, Bash and Python 3. The first replay and final replay both use the [original CPU launcher](../../2026-12-16/stock-relationships/lock.sh) pinned to the tested revision and change only the batch list. It uses the installed llama-server, localhost only, four CPU threads, a single slot and the existing Qwen2.5 3B file. The launcher verifies the weights hash. The request uses seed 42, temperature 0 and a 256 token limit. Allow local loopback access. Initial startup was blocked by the sandbox before any model request, then retried with permission.

Set the following variables in each checkout.

- **record** is the absolute path to this dated evidence directory in the documentation checkout.
- **bundles** contains the original safety probes and the already released December 16 independent evaluation in their original folders.
- **previous** is the frozen directory containing the combined predictions, receipt and scored report at f2fcb788. See the [earlier procedure](../../2026-12-16/relationship-agreement/REPRODUCE.md).
- **out** is an empty private directory outside Git. Preserve the earlier outputs when switching checkouts. Keep evaluator inputs, outputs and keys outside Git. Avoid simultaneous model servers.

## Starting point

At aad449d200a2f7a6faec7dc8f52c9f775f15b7ec, the initial run reused the standard CPU predictor binary built at 4028e51d, whose predictor sources are unchanged at aad449d2. The reproduction below rebuilds it. The file contains only developer-authored questions. The previous immutable recordings are [first predictions](first.jsonl) and [manifest](first.jsonl.manifest.json).

~~~bash
set -euo pipefail
rev=$(git rev-parse HEAD)
test "$rev" = aad449d200a2f7a6faec7dc8f52c9f775f15b7ec
old=Academy/records/2026-12-16
python3 -B "$record/convert.py" "$record/questions.tsv" > "$out/questions.jsonl"
sed -e "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$rev/" -e '/^"\$out\/run" both "\$3"/d' "$old/stock-relationships/lock.sh" > "$out/start.sh"
bash "$out/start.sh" "$out/start" "$out/questions.jsonl"
python3 -B "$old/relationship-agreement/score.py" "$record/questions.tsv" "$out/start/both.jsonl"
~~~

A development-only inspection used [Preview.swift](Preview.swift) with the first 16 developer rows. It sent only questions with existing plans to Qwen, then compared the model proposal with the host after inference. To reconstruct the exploratory prompt, reverse [notes.patch](notes.patch) against the copy of Device.swift from c57abe73 in a temporary directory. [Diagnostic output](initial-labels.txt) motivated shorter task descriptions for package counts and price basis. It was excluded from the scored comparisons. A Swift visibility error during the first composition build was fixed before executing its tests.

## Comparison runs

First at c57abe73f4a291342479ec298bf4fa53d7bf6b3a with run set to initial, then at 595f3147523195af4cdc7f1335c859cbf76109ec with run set to final.

~~~bash
d=Academy/records/2026-12-17/quantity-evidence
bash "$d/replay.sh" "$out/$run" "$bundles" "$(git rev-parse HEAD)"
~~~

The final check below also needs the scripts in this documentation checkout. Run on the clean final tested revision, not the documentation revision.

~~~bash
bash "$record/verify.sh" "$out/checks" "$bundles" > "$out/verify.log" 2>&1
bash "$record/confirm.sh" "$out/confirmation" "$out/checks"
python3 -B "$record/integrity.py" "$d" "Academy/records/2026-12-16/spoken-pilot" "$out"
python3 -B "$record/delta.py" "$previous" "$out/initial/released" "$out/final/released"
~~~

The broader replay sends one question at a time. The standard predictor saves its manifest before comparison with the released key. The app and confirmation checks receive only question text on standard input. The separate scoring process reads the expected labels and answers. The confirmation harness simulates accepting every permitted suggestion and has no inventory access. Verify all stored evidence hashes with shasum -a 256 -c sha256.txt from this documentation directory. App JSON field order and model output may vary.

## Serving vocabulary check

At 569700447632ceba932b6115da2c9b8d46c8d17b only the separate measured-question instructions and the missing F11 reference changed from 595f3147. Use the binaries from verify.sh above for the app. Rebuild the confirmation harness. The script verifies that all standard V2 sources and the readback validator match the previous revision.

~~~bash
mkdir "$out/serving-checks"
ln -s "$out/checks/standard" "$out/serving-checks/standard"
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device}.swift Evaluation/Spoken/{Readback,SpokenModel}.swift)
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/Spoken/Trial.swift -o "$out/serving-checks/spoken"
swiftc -j 1 -parse-as-library "${src[@]}" "$d/Bindings.swift" -o "$out/serving-checks/bindings"
"$out/serving-checks/bindings"
bash "$record/confirm.sh" "$out/serving" "$out/serving-checks"
~~~

The first scorer stopped at F11 on an incomplete expected role list. The question and expected count were unchanged. I added its missing roles based on the original question, which already had an expected result of 28 shirts. I rescored the saved rows and counted F11 as missed. The later run tests different instructions and is listed separately. Both use the complete role key from this record. The comparison to the previous day detected two additional reviews. The integrity check verifies that every earlier confirmed reading is unchanged. It permits additional reviews, which the value and role scorers check separately.

## Final check with measured roles

At cbea313920afd0da42380a8cc4d4f984ac5de812 run the serving vocabulary block above with new output names (replace serving-checks with measured-checks and serving with measured in the output paths). The confirmation script uses the final measurement cases only when present. The readback script is an offline evaluator. No yes is supplied in either app. The later set was locked before its first run, then used as regression after inspecting the results. The final six positive measurement questions and six traps were written by the developer during the final change.

The summary logs preserve aggregate reviewer scores and checksums. Local paths, evaluator rows and private reports are excluded. The replay files for the developer cases contain synthetic inputs or derived predictions only. Re-run grade_readbacks.py, later_grade.py and measurement_grade.py with this evidence folder as the first argument and its measured directory as the second to verify final developer scores without inference.

The measured vocabulary at cbea3139 did not recover any of the six new targets. For the last comparison at e32393b014078e24c44d9d4ea5bdace634f18987, run the same block with contrast-checks and contrast as output names. Only the model prompt for explicit measurements changed. Its two short examples show the same supply and rate in opposite orders, with a third for a sale. No case was removed. The six targets and the later set are regression data by this point. Use the contrast directory for the latest scores. Leave all earlier comparisons visible.
