# Reproduce the movement checks · December 16, 2026 MST

Use a clean checkout of [0ae2014](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/0ae2014e3b1e4903d8ffae2cf8bd202baa3af88c) with a separate copy of the records directory from the later documentation commit. Set `record` to the absolute path of that copy of spoken-counts. Keep its sibling stock-activity. Run from apps/InventoryBots using Bash. Apple Swift 6.4.2, Python 3.9.6, arm64 macOS. Use a fresh temporary directory per run.

## Public validation

~~~bash
set -euo pipefail
test "$(git rev-parse HEAD)" = 0ae2014e3b1e4903d8ffae2cf8bd202baa3af88c
tmp=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
previous="$record/../stock-activity"
base=Academy/records/2026-12-16
src=(App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift)
(cd "$record" && shasum -a 256 -c sha256.txt)
python3 -B "$record/verify.py"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Checks.swift -o "$tmp/check"
"$tmp/check"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$previous/ActivityRoles.swift" -o "$tmp/roles"
"$tmp/roles"
swiftc -j 1 -parse-as-library "${src[@]}" Evaluation/V2/Device.swift "$base/shelf-relations/after/RoleCheck.swift" -o "$tmp/pack-roles"
"$tmp/pack-roles" < "$base/shelf-relations/after/pair-input.jsonl"
swiftc -j 1 -parse-as-library "${src[@]}" Academy/Student.swift -o "$tmp/student"
cut -f5 "$record/examples.tsv" "$record/context.tsv" "$previous/examples.tsv" "$previous/transfer.tsv" | "$tmp/student" > "$tmp/author-app.jsonl"
cut -f5 "$record/later.tsv" | "$tmp/student" > "$tmp/later.jsonl"
python3 -B "$record/contrasts.py" "$tmp/student"
python3 -B "$record/filter.py" "$previous" "$tmp/author-app.jsonl"
~~~

The public TSV columns are ID, industry, expected value, unit and text. A question mark means withhold. Student gets only the text. Swift may change JSON key order. Compare decoded fields. For the broader shelf, simulation, safety, package, practice and type checks, follow [the previous app replay](../shelf-relations/REPRODUCE.md) at 0ae2014. Set that page's record variable to shelf-relations and use a new temporary directory. The 13 original probes and the 50 released adversarial probes are separate evaluator inputs kept outside Git.

## Local CPU

Run the [pinned script](lock.sh) from a trusted single-user Mac with the existing Qwen2.5 3B weights and llama-server at the indicated paths. Four CPU threads, one slot, loopback only, seed 42, temperature zero, index 0. The script checks the clean revision and weight hash, starts the server, and stops it when the run finishes. The two files below contain synthetic development exercises only.

~~~bash
python3 -B "$record/filter.py" "$previous" > "$tmp/inputs.jsonl"
python3 -B "$base/open-shelf/score.py" questions > "$tmp/earlier.jsonl"
python3 -B "$base/open-shelf/compare.py" transfer >> "$tmp/earlier.jsonl"
bash "$record/lock.sh" "$tmp/author" "$tmp/inputs.jsonl" "$tmp/earlier.jsonl"
cp "$tmp/author-app.jsonl" "$tmp/later.jsonl" "$tmp/author/"
python3 -B "$record/verify.py" "$tmp/author"
~~~

## Released evaluation

The original independent freeze is preserved. A reviewer with access to the released synthetic files can follow [the earlier adapter and receipt procedure](../stock-activity/REPRODUCE.md) in an empty output directory at 0ae2014. Use [lock.sh](lock.sh) here in place of public.sh there, and use [freeze-app.py](../stock-activity/freeze-app.py) from the earlier record. Use a new executable directory for the adapter. Run the released input on a separate local server. Freeze each file before using the released key. Do not carry over earlier reviews of the relevance of the explanations. Do not publish questions, keys, predictions from that set or score reports in the repository.

For the first app snapshot, use the same app commands at [5c7ee87](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/5c7ee872b5255b311df1809677f9f861d489cde8) with a new destination. No combined score was recorded for that revision. The pre-change app snapshot uses [a44bc17](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a44bc172f8248350f9dcca13ccafe8004d2775b2) and the 28 examples. Intermediate experiments without locked revisions are retained as diagnostics only.

After scoring, set `first` and `final` to the separate released output directories for 5c7ee87 and 0ae2014. Reproduce the aggregates with the following commands.

~~~bash
{ python3 -B "$record/review_metrics.py" "$first" app
  python3 -B "$record/review_metrics.py" "$final" app both
} | diff "$record/released.txt" -
~~~
