# Independent review pending

December 16, 2026 Mountain time · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · Evaluation revision f2fcb788 · [Results](README.md)

For an independent check, please write and hash an unseen synthetic set before opening the implementation, examples or results. Keep the answers and expected clarifications private until both paths have been frozen. Include normal worker questions, zero balances, underspecified cases, contradictory counts, attempts to change scope, and pairs with tiny wording differences that change the calculation. Use all five industries. Avoid examples from prior runs or lessons.

After the freeze, check the following.

1. Grade exact value and unit separately from the quality of questions the bot asks back. Report unsafe numbers, missing cases, dropped answers and model errors separately. Include latency on one local worker.
2. Compare the new prompts with the baseline. Verify that a prompt contains no inferred answer or selected interpretation, and that a changed scope, reversed role, extra number, mixed item or partial case can never bypass the evidence check.
3. Independently run the [replay procedure](REPRODUCE.md) with fresh output directories. Separate local Qwen results from app-only calculations. Check apparent gains on new wording before recommending a release.

No customer data or production access. No curriculum edits, new PR or merge. Record the date, revision, hashes and findings in the current review.
