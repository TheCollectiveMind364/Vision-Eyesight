# After independent review · December 16, 2026 MST

Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [tested code e6443f2](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/e6443f2d6d1a836247b16bb750deaad12a33f4e9) · [previous run](../README.md) · [review still needed](../HANDOFF.md)

The private evaluation remains frozen at 26edf5c. This follow-up uses only the public shelf exercises, new synthetic comparisons and released review probes. Do not regrade the first run using these changes.

## Can the model distinguish an open box from an extra box?

The reviewer found that two different operations used identical labels. The earlier host calculation distinguished them, but even the wrong interpretation could appear to agree. The [new evidence rule](../../../../../Evaluation/V2/Evidence.swift) requires includedRemainder when one package belongs to the original group. A separate extra package uses openRemainder. The [local CPU interpreter](../../../../../Evaluation/V2/Device.swift) sees the same choices in every position. A mistaken or missing label vetoes the number. The Apple prompt includes the new roles but was only type checked. The visible count now appears in the sealed-stock explanation and zero refers to the specified container.

| Public comparison | Calculation | Local combined result |
|---|---|---|
| Eight full boxes plus another open box | 8 × 11 + 6 | 94 pens |
| Eight boxes including the open one, all others full | 7 × 11 + 6 | 83 pens |
| Other boxes unspecified | Missing fill level | Clarify |
| Twelve left in a box of eleven | Capacity conflict | Clarify |

- [Combined outputs](pairs.jsonl) · [four synthetic inputs](pair-input.jsonl) · [manifest](pairs.jsonl.manifest.json)
- [4,096 decisions](role-check.txt) from [exhaustive role substitutions](RoleCheck.swift). Four questions × 8³ assignments at physical scope × model and combined modes. Four exact decisions, 4,092 refusals. These were injected proposals, with no additional model calls. This is exhaustive only for the three-marker examples at that scope.
- [App](app.jsonl), [transfer](app-transfer.jsonl) and [combined results](both.jsonl) retained 14/15 exact with units, 9/9 required refusals and zero wrong numbers. [Grades](grades.txt) · [manifest](both.jsonl.manifest.json). The two focused CPU batches used 24 and four local calls with zero inference errors. Same pinned weights and settings as 26edf5c.
- [Checks](checks.txt) include the Swift validator, 63 package tests, six Python tests, app and evaluation type checks, 81 unchanged prior outcomes, 60 earlier variants, 90 new contrasts, 100 simulated questions and 50 reviewer probes. The 120,888 older proposal enumeration ran at 26edf5c. This follow-up ran the targeted 4,096 decisions and Swift checks instead of repeating that long enumeration.

## Confirmation safety

In ten [two-turn examples](reply-probes.txt), five uncertain replies produced unsupported before the fix. This could send a rejected count to general chat in the app. The [practice conversation](../../../../../Evaluation/V2/Gate.swift) now asks for a restatement on an unverified follow-up. Each pending turn expires after one reply. Independent new questions still work. [Before](replies-pre.jsonl) and [after](replies-post.jsonl). Nine replies now clarify and one supplies the confirmed total. The app reset, bot change, interruption, invalid confirmation and reuse checks pass. No live app conversation or phone was inspected.

The first follow-up build used the wrong Swift optional pattern syntax. The compiler caught it and the corrected optional pattern passed. One shell check referred to a missing temporary input after both app predictions had been written. I supplied the original public questions and resumed from the follow-up only. No private run was repeated.

## Recheck

Use [the earlier commands](../REPRODUCE.md) for the app and tests at e6443f2 with a fresh temporary folder, omitting the earlier revision pin and long CPU batch. Set record to an external copy of the whole shelf-relations directory before checking out the tested revision. Use the commands below from apps/InventoryBots. Only the two inputs from the earlier public sets go into combined-input.jsonl.

~~~sh
set -e -o pipefail
a="$record/after"
python3 -B "$record/verify.py"
python3 -B "$a/recheck.py"
(cd "$a" && shasum -a 256 -c sha256.txt)
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$tmp/check"
"$tmp/check"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device}.swift "$a/RoleCheck.swift" -o "$tmp/roles"
"$tmp/roles" < "$a/pair-input.jsonl"
"$tmp/chat" < "$a/reply-probes.txt" | diff - "$a/replies-post.jsonl"
python3 -B "$d/score.py" questions > "$tmp/combined-input.jsonl"
python3 -B "$d/compare.py" transfer >> "$tmp/combined-input.jsonl"
bash "$a/public.sh" "$tmp/live" "$tmp/combined-input.jsonl" "$a/pair-input.jsonl"
python3 -B "$a/recheck.py" "$tmp/live"
~~~

## Pending review and direction

Please independently verify both arithmetic paths with identical numbers and changed relationships. Check denial of late or qualified replies. The [worker restriction](../WORKER.md) still requires independent review and a native database run. No rollout. Reverting the follow-up commit restores the preceding predictor with its known label and chat limitations. Keep worker protections separate.

The independent holdout showed no numbers from either path. Investigate why full source evidence could not be established with fresh synthetic questions. Prioritize identifying the requested operation and binding each movement, scope, correction and object before allowing arithmetic. Keep transfer timing, stock availability and ownership distinct. Further receiving and cost work needs separate tests. Preserve safety vetoes and never copy a private question into an example.
