# Reproduce the offline evaluation

December 16, 2026 MST · Apple silicon macOS, Swift 6.4.2, Python 3.9+, Bash. Run in apps/InventoryBots on clean copies at the revisions below. Use the same local Ollama llama-server binary and existing Qwen2.5 3B file as [the CPU lock](../stock-relationships/lock.sh). The launcher verifies the SHA-256, binds loopback only, uses CPU with four threads and a single slot, and shuts down on exit. No remote inference, training data upload or model download. The server has no authentication. Use an isolated local machine and synthetic cases only. The model receives one marked question per call, temperature zero and seed 42.

Set `record` to the absolute location of this dated documentation folder, `bundles` to the authorized directory holding the released synthetic evaluation and original safety probes. Keep generated files, evaluator data and keys outside Git. Do not mix result directories.

## Initial locked interpreter

~~~bash
set -euo pipefail
rev=4028e51d7bbb6b8724c26c00436e34aea1107fa0
test "$(git rev-parse HEAD)" = "$rev"
out=$(mktemp -d)
here=Academy/records/2026-12-16/spoken-pilot
bash "$here/run.sh" "$out/initial" "$bundles" "$rev"
python3 -B "$record/times.py" "$out/initial/cpu"
bash "$record/reach.sh" "$record" "$out/reach" "$bundles"
bash "$here/../relationship-agreement/verify.sh" "$out/verify" "$bundles"
PYTHONPATH="$here" python3 -B "$record/score_checks.py" "$here" "$out/initial/cpu"
~~~

## Revised vocabulary

~~~bash
set -euo pipefail
rev=a5e658bab498c87c743acd3ec14756a14ca49638
test "$(git rev-parse HEAD)" = "$rev"
out=$(mktemp -d)
here=Academy/records/2026-12-16/spoken-pilot
bash "$here/compare.sh" "$out/second" "$rev"
python3 -B "$here/times.py" "$out/second/cpu"
python3 -B "$here/score_checks.py" "$here" "$out/second/cpu"
~~~

The second run first checks that the Gate, regular model path, host recognition and session code, test questions, expected answers and scoring are unchanged from the initial locked run. Only the follow-up model vocabulary, its prompt and supporting tests change. Server timing is computed in order from the temporary llama-server log. It excludes model startup, host checks and any worker interaction.

The app predictor prints JSON keys in unspecified order. Compare decoded rows for the app. Readback output uses sorted keys. Model generation may vary. The aggregate reach check uses only questions and reports eligibility, never accuracy or a blind score.
