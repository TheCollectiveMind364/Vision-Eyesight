# Empty tray regression · December 16, 2026 MST

Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [earlier label diagnosis](../labels.txt) · [output](verified-output.txt)

Claude independently reported a combined refusal for public probe p12 at a14c893. His updated review has SHA-256 d77353e2686cfd4610f188029474a11261d9a075086a7a8cd49a235d8ffe5b7e. I extracted only that released synthetic probe from the separate probe file. One open tray has capacity seven and explicitly contains nothing. The expected count in that tray is zero rolls.

| Revision | Qwen package label | Capacity label | Combined result |
|---|---|---|---|
| a14c893 | containerCount | packSize | Refused at modelMismatch |
| a2484e4 | emptyContainer | packSize | 0 rolls |

I passed each raw model label set to Gate.evaluate with the original text. Both versions also rejected a deliberately incorrect ordinary containerCount proposal. The [empty package prompt](../../../../../Evaluation/V2/Device.swift) already in the later revision resolved this probe. The [agreement requirement](../../../../../Evaluation/V2/Evidence.swift) remains in force. No predictor, model weights, lesson or scoring change was necessary. This was one public probe per revision, not a rerun of the other 49 or the private 100. The updated revision awaits independent verification.

## Reproduce

From apps/InventoryBots with Apple Swift 6.4.2, the existing pinned local Qwen2.5 3B weights, four CPU threads, temperature zero, seed 42 and a fresh localhost server per revision. The first setup attempt pointed to the weights one folder too deep and stopped before inference. Correcting the temporary link allowed both checks to run. No model download or live service was involved.

~~~sh
set -e -o pipefail
o=Academy/records/2026-12-16/shelf-relations
r=$(mktemp -d)
cp "$o/labels.sh" "$o/p12/Labels.swift" "$r/"
printf '%s\n' '1 open tray of 7 rolls with none left. how many rolls?' > "$r/input.txt"
test "$(shasum -a 256 "$r/input.txt" | cut -d' ' -f1)" = d7899af57d9af26fa214afbc4bfde13b348d0a60e2bcd3ab5bfa90de3856a01f
bash "$o/p12/replay.sh" "$r" | diff - "$o/p12/verified-output.txt"
~~~

## Independent scoring handoff

The existing two 100-row prediction files were frozen at 26edf5c5e4bd9430c1c6ef224d29b1cd5031fc9c. I verified all six checksums, exact ID order and both receipts against the source questions again. No key was opened and no private prediction was regenerated. See [the earlier record](../README.md) for the separate status totals. The private artifacts remain outside Git.
