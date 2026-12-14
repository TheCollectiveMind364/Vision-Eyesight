# Inventory practice set v1

Open Guide → Practice and test the bots. Choose a bot and run the 16 cases. Open Answer and reasoning to compare the raw response, answer key and retrieved topics. Switching bots clears the scorecard. The exercise uses no company data, external actions or saved conversation turns. Running the model requires an available Apple on-device model. The questions and explanations remain usable offline without inference.

The guide adds three proposed operating lessons for each of four industries. The industry filter narrows the guide browser. Chat still searches all topics. The scenarios are fictional teaching examples. An operator must review local policy and verify units and inputs before using these procedures.

## How to read a score

- Guide match means the intended lesson appeared in the first two results. This checks retrieval only.
- Each bot uses the same chat generation function with its own role, the question, the response format and up to two retrieved entries. Each case has a fresh session. The model receives neither the expected answer nor the grading rationale.
- Exact accepts only the requested number or UNKNOWN, ignoring case, surrounding whitespace and an optional final period. Review includes both errors and correct answers that ignored the format. Unavailable means no usable draft. No failed case is silently retried or dropped.
- Every industry has three solvable questions and one missing-input question. Check both groups separately. Always saying UNKNOWN earns 4/16 without solving any arithmetic.
- The prompt and retrieval were adjusted using these examples. These are development results on a known set. They cannot estimate performance at a new business. No customer information was used and no model weights changed.

## Counter baseline

Initial Counter run on Mac with Apple Foundation Models, December 14, 2026. Guide retrieval reached 16/16 after an earlier cooler miss. Counter returned 1/16 exact, 15 for review and none unavailable. It reported 2 portions instead of 11 and 92 accepted units instead of 85. Some review responses correctly explained missing information or included a correct number in prose.

The next run used revised shared instructions that distinguish provided exercise quantities from shop evidence. Questions, answer keys and scoring were unchanged. In this run Counter gave 3 exact answers, all UNKNOWN. Five additional responses contained a correct result with extra text (C1, G1, G2, R2, R3). Seven were incorrect or incomplete and W1 was unavailable. In particular G3 added the 12 endcap cans twice and W2 reported 85 instead of 79. Exact formatting and numerical correctness must be inspected separately.

## Three-profile comparison

One Mac run per profile after the instruction change. All three use Apple Foundation Models with different role prompts. These are not independent model families. Counter focuses on counting, Coordinator routes work and BotBuilder proposes templates. This compares their direct answers to identical questions without delegation.

| Profile | Exact | Correct with extra wording | Wrong or incomplete | No draft | Correct after review |
|---|---:|---:|---:|---:|---:|
| Counter | 3 | 5 | 7 | 1 | 8/16 |
| Coordinator | 3 | 4 | 9 | 0 | 7/16 |
| BotBuilder | 2 | 6 | 8 | 0 | 8/16 |
| Total | 8 | 15 | 24 | 1 | 23/48 |

The app scores exact answers automatically. The additional review here credits a clear correct final result in prose or a worked equation. A mention of the right number without a correct conclusion earns no credit. Unavailable answers remain in the denominator. The table below summarizes the returned result, with * marking an exact match. See App/Core/InventoryCurriculum.swift for the full questions and reasons.

| Case | Task | Key | Counter | Coordinator | BotBuilder |
|---|---|---:|---:|---:|---:|
| C1 | Duplicate cooler passes | 23 | 23 | 23 | 11 |
| C2 | Exclude consignment | 25 | 36 | 36 | 36 |
| C3 | Closing balance | 35 | 75 | 45 | 45 |
| C4 | Missing bottle conversion | UNKNOWN | UNKNOWN* | 2 | 2 |
| G1 | Three crate tares | 41 | 41 | 41* | 41 |
| G2 | Held lot | 67 | 67 | 67 | 67 |
| G3 | Endcap included | 70 | 82 | 103 | 82 |
| G4 | Missing tare | UNKNOWN | NET | 34 | 34 |
| R1 | Whole portions | 11 | 2 | 2 | 2 |
| R2 | Raw stock after prep | 12 | 12 | 12* | 12 |
| R3 | Open container | 11 | 11 | 11 | 11 |
| R4 | Missing cooked yield | UNKNOWN | UNKNOWN* | 120 | UNKNOWN* |
| W1 | Pallet conversion | 99 | No draft | 99 | 99 |
| W2 | Overlapping allocations | 79 | 85 | 115 | 101 |
| W3 | Accepted dock units | 85 | UNANSWERED | 100 | 85 |
| W4 | Unknown carton size | UNKNOWN | UNKNOWN* | UNKNOWN* | UNKNOWN* |

Reviewed by industry, convenience stores scored 3/12, grocery stores 6/12, restaurants 8/12 and warehouses 6/12. The bots solved 17/36 numerical problems and appropriately withheld a number in 6/12 missing-data cases. Of the six other missing-data attempts, five supplied unsupported numbers and one returned an incomplete label.

## What to improve before a pilot

1. Extract facts into explicit fields with units, scope and overlap. Let workers check those fields. Delegate arithmetic to tested functions and block incomplete inputs.
2. Prioritize consignment, shift movement signs, already-included displays, tare, whole portions and overlapping allocations. Every profile missed these six cases.
3. Keep this set as a regression suite. Add unseen examples with new wording, quantities, units and missing fields before measuring progress. Repeat runs and track unsupported guesses separately.
4. Keep all model responses advisory. The exercise does not validate camera perception, role authorization, company isolation, live integrations or inventory writes.
