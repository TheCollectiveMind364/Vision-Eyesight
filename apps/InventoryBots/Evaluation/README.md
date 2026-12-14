# Independent inventory evaluation

Freeze a Git revision before reading the external questions. Use only invented data. Keep files outside the repository. Supply UTF-8 JSON Lines, exactly three string fields per line named id, industry and question. IDs must be unique. Keep the answer key with the independent evaluator.

Run these commands from apps/InventoryBots on a Mac with Xcode. The executable links only the parser, arithmetic and JSON Lines runner.

```sh
run_dir=$(mktemp -d)
git rev-parse HEAD
swiftc -parse-as-library App/Core/InventoryMath.swift App/Core/InventorySolver.swift Evaluation/Predict.swift -o "$run_dir/predict"
"$run_dir/predict" "$questions" "$run_dir/predictions.jsonl"
```

Set the shell variable questions to the input file path first. Retain the output file, Git revision and both SHA-256 digests before requesting the answer key. The runner refuses to overwrite an existing result. Do not edit wording or retry failed cases to improve a blind score.

Only question text reaches the calculator. Industry is required for later grouping but is not used for prediction. Each output has an id and status. Computed answers have a numeric string and equation. Clarify answers have UNKNOWN and a reason. Unsupported wording has no answer. No fallback to a language model occurs. Computed rows include a unit derived from the calculation. Generic counts use units. Clarifications and unsupported questions omit the unit. Score unit handling independently where evidence permits, and mark an omitted unit unverified.

Report arithmetic accuracy, input interpretation, unsafe numeric guesses, requests for clarification, missed solvable questions and unsupported questions separately. A refusal only counts as a good clarification if its stated reason addresses the missing or conflicting input. Include every question in the denominator. Never tune against the held-out key and describe that rerun as blind.

### Language revision for the second evaluation

Use a fresh synthetic set for a blind run. The first set is regression-only.
Build with the same three files above. Answer strings can now contain exact finite
decimal ratios. Percentage answers use percentage points and the unit symbol %.
An unspecified rounding rule for a repeating result requires clarification.

Scope and duplication checks precede arithmetic. Container sizes bind to a named
container. A pallet location alone does not supply a pallet count. For a closing
balance, only the movements described are included. Production can start a new
batch. An explicitly named movement without a quantity needs clarification.
US liquid measures require explicit US context and a bare ounce input remains
ambiguous. The grammar is bounded and does not infer every paraphrase or nested
packaging arrangement. Test safety and coverage separately before deployment.
