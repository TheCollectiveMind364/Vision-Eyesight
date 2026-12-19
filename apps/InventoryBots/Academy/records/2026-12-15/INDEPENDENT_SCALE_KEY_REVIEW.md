# Independent Academy check: whether a scale reading includes the bowl

December 15, 2026 (MST). Reviewed the public synthetic G3 benchmark in [consolidated draft #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) at `188c6ee412061382f978b69cbe3a00a9868a6827`. Separately ran three synthetic scale controls on [draft #172](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/172), `1df39cf24ec27a4456bb6d3fc9cfce7bab917152`. Do not mix the two revisions’ results.

## Pinned local Swift practice controls (#172)

Compiled the unchanged Academy Student and its six local Swift sources with `swiftc -j 1 -parse-as-library` on macOS, then fed it the three prompts below in order. This was the local `Gate.practice` path, not model inference.

| Prompt | Expected | Actual |
| --- | --- | --- |
| A tray of plums weighs 740 grams including the tray. The empty tray weighs 90 grams. How many net grams of plums? | 650 g | 650 g, correctly subtracting the tray |
| I zeroed the scale with the empty tray on it. It shows 740 grams after I added the plums. The empty tray weighs 90 grams. How many net grams of plums? | 740 g; no second subtraction | No number; generic clarification |
| With the tray of plums on the scale, it shows 740 grams. The empty tray weighs 90 grams. How many net grams of plums? | Ask whether the scale was zeroed with the tray on it | No number; generic clarification |

Both nonnumeric outputs said “Confirm scope, relationships and quantities. Unverified clause or cue.” The already-zeroed reading was a missed exact answer; the other case withheld appropriately but did not ask the specific question.

## Archived G3 key (#177)

G3 gives a reading of 2160 g with blueberries in a 160 g bowl but never says whether the scale was zeroed with the empty bowl on it. The archived 2000 g key assumes a gross reading. If already zeroed, the answer is 2160 g. The archived response withheld a number and gave a generic clarification. Keep the original row and grade intact; treat the exact-answer key as provisional and evaluate whether the response actually asks about tare. To make the exact-answer case unambiguous, specify that the reading includes the bowl and that the scale was not zeroed with the bowl on it.

The #177 notes attribute the 120,888-proposal exhaustive run to `271965d`, before the final edits. Do not report that total as a full test of the #177 head. No existing keys, scorer, solver, or archived results were changed; no customer data or release recommendation.
