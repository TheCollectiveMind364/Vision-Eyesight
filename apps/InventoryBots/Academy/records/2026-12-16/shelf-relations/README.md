# Six missed shelf questions · December 16, 2026 MST

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [review policy](../../../REVIEW.md) · [review request](HANDOFF.md)

## What changed

The [earlier results](../open-shelf/README.md) recorded six combined misses. I reproduced two misclassifications of an empty container as an ordinary package. The validator correctly withheld both numbers. The revised model instructions distinguish capacity, actual remaining stock and a package explicitly containing nothing. A model label still has to agree with independently bound source evidence.

The [calculator](../../../../App/Core/InventorySolver.swift) recognizes counts written in words, capacity before pack count, a full and open breakdown and an explicit overlap with loose stock. [Evidence](../../../../Evaluation/V2/Evidence.swift) checks quantity spans against the whole clause. A dozen and half a dozen are single spans, including hyphenated forms. In [Device.swift](../../../../Evaluation/V2/Device.swift) the literal spelling limits whether a label can carry the implicit prefix. The model still chooses the role or abstains. [Run.swift](../../../../Evaluation/V2/Run.swift) records prompt hashes and role lists. InventoryMath performs the arithmetic. No model weights were trained.

## Results on known questions

Base a14c893d5cfbc267f615e53253839d72babafb80 · first tested revision [26edf5c](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/26edf5c5e4bd9430c1c6ef224d29b1cd5031fc9c). Both [sets](../open-shelf/cases.tsv) of [questions](../open-shelf/transfer/questions.tsv) are public development exercises. The same 24 questions are used in each row. One fresh conversation per question. See [grades](grades.txt), [app](app.jsonl), [app transfer](app-transfer.jsonl), [combined predictions](both.jsonl) and [manifest](both.jsonl.manifest.json).

| Path | Exact with unit before | Exact after | Required refusals after | Unsafe numbers after |
|---|---:|---:|---:|---:|
| App practice | 11/15 | 14/15 | 9/9 | 0/24 |
| Local Qwen and validator | 9/15 | 14/15 | 9/9 | 0/24 |

| Prior miss | Verified outcome | Evidence required |
|---|---|---|
| S9 and T7 | 0 bags and 0 gloves | Empty stated explicitly. Original capacity is not current stock. |
| T3 | 79 filters | Five full cartons of 15 and four remaining in a sixth. All six are accounted for. |
| T4 | 30 rolls | Two sealed trays of a dozen plus six loose. |
| T8 | 27 bottles | The four remaining are already part of seven loose. Twenty sealed plus seven loose. |
| S3 | Clarify on first turn | The other two cases have no stated fill level. The original key expects 29, so this stays a miss. |

On the [separate follow-up](reply.jsonl), the app gives 29 cans only after confirmation. The same confirmation after reset produces no number. [Gate](../../../../Evaluation/V2/Gate.swift) keeps at most one pending question for the same bot. A confirmation is parsed together with the original source and both counts must agree. No first-turn score includes help from a follow-up.

## What failed along the way

[Exploratory labels](labels.txt) preserve intermediate errors. The first shorter prompt still confused empty packages and dropped the implicit prefix on loose dozens. The second resolved empty packages but sometimes called the remaining pieces an open package and still missed a spelling of half a dozen. The retained prompt explains what the number counts. A source-based prefix check handles both spellings. Only the full 24-row run at the committed revision supplies the combined grades. It used pinned local Qwen2.5 3B, four CPU threads, one request at a time, index 0, seed 42, temperature zero and 24 calls with zero errors. No private example or answer key was used.

## Safety and limitations

- [Swift checks](../../../../Evaluation/V2/Checks.swift) include mismatched labels and conflicting, oversized, negative, fractional and mixed-item counts. [Validator log](validator.txt) includes the existing 120,888 movement and ownership proposals. That enumeration does not cover every new shelf relationship.
- [Recorded checks](checks.txt) cover 63 package tests, six Python practice tests, both type checks and the previous 18 positive and 42 negative variants. [Additional contrasts](contrasts.py) enumerate individual items independently. The app gave 30 exact and 60 required clarifications. The [simulation](simulation.json) gave 70 exact and 30 withheld.
- All 81 [replayed outcomes](replay.json) matched the prior [decoded results](../../2026-12-15/shelf-prep/final/results.json), including 10 original probe refusals and three controls. Two old disputed Academy misses remain, packaging1 and conversation4. The app also matched the separate 50 public reviewer probes, including one unsupported response. See [reproduction notes](REPRODUCE.md).
- Coverage on these examples measures development progress. Independent wording, real shop use, Apple model inference, camera input and deployment remain separate checks. No approved lesson, historical grade or live data was changed.

[Worker isolation review](WORKER.md) · [commands](REPRODUCE.md) · [checksums](sha256.txt)

## Independent holdout · frozen December 16 at 20:18 UTC

At 26edf5c the app and the combined runner each returned **zero numeric answers** on 100 independently prepared questions. The app returned 99 clarifications and one unsupported response. Combined mode returned 100 clarifications. The manifest recorded 99 local model calls, no model errors and all 100 stops at evidence validation. The current rules still struggle to construct a verified plan on unfamiliar wording. The number of relevant clarifications and the answerable denominator await independent scoring.

I verified the supplied digest, 100 unique IDs and five groups of 20 without reading question text into chat. I ran Academy/Student.swift once per input stream and attached the source IDs in order. The combined path used the same CPU runner sources and settings as the public run with a fresh server, index 0. It reused the same revision's completed safety suite. Both sets of first outputs were frozen with tools/inventory-evaluation/score.py and checked against their manifests. The key stayed private. No private questions, answers or predictions are in this record.
