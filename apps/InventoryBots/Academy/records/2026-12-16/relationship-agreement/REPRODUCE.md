# Reproduce the local interpretation checks

December 16, 2026 MST · Developer evaluation · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177)

Use Bash, macOS on Apple silicon, Apple Swift 6.4.2 and Python 3.9+. Use separate clean checkouts or archive copies and an empty output directory. Start in apps/InventoryBots. Set record to the absolute path of this evidence folder in the documentation checkout. Set bundles to the authorized local folder containing safety-probes and independent-evaluation-dec16. The second set has already been released and is useful only for regression. Keep all evaluator questions, answers, raw predictions and per-item reports outside Git.

## Frozen baseline and diagnostics

At 88914bc276b938377a54d3dcf75765f1038a7963, the previous [CPU launcher](../stock-relationships/lock.sh) was used with only its pinned code revision changed. This used the existing model file, never a download. The fresh set consists of four groups of four developer questions written before changing the prompt, with expected values or abstentions fixed in the TSV. Its wording and structure were informed by earlier work.

~~~bash
set -euo pipefail
out=$(mktemp -d)
old=Academy/records/2026-12-16/stock-relationships
test "$(git rev-parse HEAD)" = 88914bc276b938377a54d3dcf75765f1038a7963
sed "s/380f7aac2a08fb349d97c770223f1bba2be2b4a1/$(git rev-parse HEAD)/" "$old/lock.sh" > "$out/baseline"
python3 -B "$old/grade.py" > "$out/dev.jsonl"
bash "$out/baseline" "$out/cpu" "$record/fresh.jsonl" "$out/dev.jsonl"
cmp "$out/cpu/earlier.jsonl" "$old/combined.jsonl"
python3 -B "$record/score.py" "$record/fresh.tsv" "$out/cpu/both.jsonl"
~~~

For the diagnostic only, select the ordered IDs in [diagnostic-ids.txt](diagnostic-ids.txt) from fresh.tsv followed by the earlier questions.tsv. Run the fifth column through [Labels.swift](../stock-activity/Labels.swift) as the entry point instead of Local.swift and Run.swift, using the same server settings. Compare [original](original-labels.tsv) and [exploratory](first-trial-labels.tsv) labels. Each line has the proposed interpretation, decision stage and any verified value. These 13 questions were selected because the model had already failed them. The exploratory prompt was a temporary draft. The frozen comparison below uses the actual committed prompt, including the subsequent revisions to wording and examples.

## Committed candidate

At f2fcb7881beaaf630debb91265ccd80853aef3b9, use the following commands. The scripts run from apps/InventoryBots. Use fresh destinations for every run. The native local runner checks the Qwen2.5 3B GGUF SHA-256 against 5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6. One loopback-only llama-server slot, CPU only, four threads, 2048-token context, temperature zero, seed 42 and index zero. No external API or user history. The runner sends only synthetic question text. It ignores industry, ID and expected answer.

~~~bash
set -euo pipefail
test "$(git rev-parse HEAD)" = f2fcb7881beaaf630debb91265ccd80853aef3b9
out=$(mktemp -d)
bash "$record/verify.sh" "$out/checks" "$bundles"
bash "$record/replay.sh" "$out/combined" "$bundles"
bash "$record/probes.sh" "$out/combined" "$bundles"
bash "$record/app-replay.sh" "$out/combined" "$bundles" "$out/checks"
cut -f5 "$record/later.tsv" | "$out/checks/student" > "$out/app.jsonl"
python3 -B "$record/score.py" "$record/later.tsv" "$out/app.jsonl"
bash "$record/extra.sh" "$record" "$out/combined"
(cd "$record" && shasum -a 256 -c sha256.txt)
~~~

The replay script reuses the earlier checked launcher with the new source pin and four sequential inputs. It freezes the released predictions and runs the existing scorer. The separate extra script reuses that executable with a fresh local server. On the developer TSVs, require exact decimal and unit equality. A number on an incomplete question is unsafe. A missing record, changed ID, inference error or hash mismatch invalidates a combined comparison. App records from Student.swift have no IDs and are scored in input order. The published safety probes allow either a correct answer with its unit or a clarification except for mandatory controls and the mandatory refusal. Human review of clarification quality is separate.

The comparison also requires the local released-regression-380f7aa folder from the previous checks. Run `python3 -B "$record/compare.py" "$previous" "$out/combined/released"` with previous set to that folder. It verifies prior prediction hashes, both data set hashes, coverage, score IDs and exact numbers before reporting additions and losses. In the reviewed run, all eight model mismatch messages occurred on correct app controls. The eight mismatches and the 20 required refusals therefore leave 56 answerable misses at the evidence stage.

The candidate was committed before the 16 later questions were written. The developer wrote and graded these too. Their mix of direct and conversational wording does not establish performance in real stores. The separate frozen datasets have different denominators and overlapping concepts. Do not pool them into a single accuracy claim.

To verify the developer tables without model access, use the following commands from apps/InventoryBots. Copy the later app rows under the adapter's conventional file name in a temporary directory.

~~~bash
old=Academy/records/2026-12-16/stock-relationships
python3 -B "$record/score.py" "$record/fresh.tsv" "$record/before.jsonl" "$record/fresh-answers.jsonl"
python3 -B "$record/score.py" "$old/questions.tsv" "$old/combined.jsonl" "$record/development-answers.jsonl"
python3 -B "$record/score.py" "$record/later.tsv" "$record/later-answers.jsonl"
python3 -B "$record/score.py" "$record/fresh.tsv" "$record/app.jsonl"
tmp=$(mktemp -d)
cp "$record/later-app.jsonl" "$tmp/app.jsonl"
python3 -B "$record/score.py" "$record/later.tsv" "$tmp/app.jsonl"
~~~
