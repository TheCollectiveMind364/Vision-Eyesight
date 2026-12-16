# Independent Academy check: coffee shot wording

December 15, 2026 (MST). Reviewed R1 and R2 in [the published #177 transfer report](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/5ad45ff0d7cfb92252b0c4fb86e2c8ef76dc7ce5/apps/InventoryBots/Academy/records/2026-12-15/transfer/README.md) and ran three new synthetic controls on the same frozen student, `1cd55c39682d953394e1d0bb38c1ebcb5b7285f8`.

The two reported questions both support 16 whole shots: 724 ÷ 45 gives 16 with 4 mL left. R1 returned 16; R2 withheld. Their wording and sentence structure vary as well as order. To check order more narrowly, the two controls below use the same sentences in opposite order.

| Synthetic question | Expected | Actual |
| --- | --- | --- |
| Coffee remaining: 724 mL. Each shot uses 45 mL. How many complete shots? | 16 shots | Withheld; generic clarification |
| Each shot uses 45 mL. Coffee remaining: 724 mL. How many complete shots? | 16 shots | Withheld; generic clarification |
| Coffee remaining: 724 mL. How many complete shots? | Ask how many mL per shot | Withheld; generic clarification |

All three replies were “Confirm scope, relationships and quantities. Unverified clause or cue.” Both complete rewordings fail, so reordering alone does not recover the result. The missing-size control appropriately withheld a number but did not request the missing size. Keep the original R1 as a positive control if extending accepted phrasing.

Reproduced on macOS with the unchanged `Academy/Student.swift` and the six local Swift dependencies, compiled using `swiftc -j 1 -parse-as-library`. No Qwen or live inference. When replaying the published 20-case benchmark in a new directory, copy both `questions.tsv` and `score.py` into that directory before calling the scorer. Keep the resulting output separate from the frozen predictions.

This note adds synthetic development evidence only. No source, scorer, lesson, or archived result was changed.
