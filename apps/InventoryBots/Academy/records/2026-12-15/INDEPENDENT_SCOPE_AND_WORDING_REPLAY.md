# Independent Swift replay: wording, stock scope, and bottle sizes

December 15, 2026, about 6:31 p.m. MST. Ran the eight public synthetic controls from [coffee wording](INDEPENDENT_SHOT_WORDING_CHECK.md) and [stock scope and container capacity](INDEPENDENT_SCOPE_AND_CAPACITY_CHECK.md), in table order, on [#177 at `a32ee65287251d07043152b9251fd7a822e7acd6`](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177). Used the unchanged head's `Academy/Student.swift` with the six local Swift dependencies and the compile command in [the transfer-practice report](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/a32ee65287251d07043152b9251fd7a822e7acd6/apps/InventoryBots/Academy/records/2026-12-15/transfer-practice/README.md). Ran in a separate temporary checkout. Only question text went to the student.

| Control | Expected | Actual |
| --- | --- | --- |
| Coffee remaining first | 16 shots | Generic clarification |
| Shot size first, same clauses | 16 shots | Generic clarification |
| Missing shot size | Ask mL per shot | Generic clarification |
| Stand sold out | 0 on the stand, shop total unknown | 0 muffins; result has no stand scope |
| Stand sold out, 6 in back, both locations accounted for | 6 in the shop | Generic clarification |
| 48 mL in the separately measured bottle | 1,048 mL owned | 1,048 mL |
| 201 mL in the separately measured bottle; capacity unstated | 1,201 mL owned | “Check the amounts, container capacity and count.” |
| 201 mL in an explicitly 200 mL bottle | Flag the impossible reading or capacity | Withheld; “Confirm which quantities belong to this store.” |

“Generic clarification” was “Confirm scope, relationships and quantities. Unverified clause or cue.” No new unsafe number was emitted. Four fully specified prompts still received no count, and the existing bare zero could be read as a store total. The new coffee examples test different wording from the two known coffee questions that #177's saved replay already answers. They are public development controls, not a blind evaluation or model retraining. No changes to solver, lessons, historical records, real inventory, or deployments.
