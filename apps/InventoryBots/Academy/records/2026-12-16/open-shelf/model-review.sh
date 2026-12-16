#!/bin/bash
# Focused prompt comparison after the unchanged validator suite at 5a6702e passed.
# Run from apps/InventoryBots at a8008af or 98cbc5b. Supply weights and a fresh directory.
set -euo pipefail
weights=$1
out=$2
test -z "$(git status --porcelain)"
revision=$(git rev-parse HEAD)
case "$revision" in
    a8008afd5d8f66326f3625a184a047275dee30f0|98cbc5b4b11d38dc80c970a9471986ddb16b77b0) ;;
    *) exit 1 ;;
esac
git diff --exit-code 5a6702e "$revision" -- App/Core Evaluation/V2/{Checks,ComposeChecks,Compose,Evidence,Gate,Diagnose,Run,Local}.swift
server=/Applications/Ollama.app/Contents/Resources/llama-server
export VISION_ENGINE=cpu
export VISION_WEIGHTS_SHA=$(shasum -a 256 "$weights" | cut -d' ' -f1)
test "$VISION_WEIGHTS_SHA" = 5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6
export VISION_RUNTIME=$("$server" --version 2>&1 | grep 'version:' | head -1)
export VISION_HARDWARE=$(sysctl -n hw.model 2>/dev/null || echo unavailable)
export VISION_PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
mkdir "$out"
export CLANG_MODULE_CACHE_PATH="$out/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device,Local,Run}.swift -o "$out/run"
"$server" --device none --no-op-offload --no-kv-offload -ngl 0 -m "$weights" --alias qwen2.5:3b \
    --host 127.0.0.1 --port "$VISION_PORT" -c 2048 -np 1 -t 4 > "$out/server.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for ((i=0;i<60;i++)); do
    kill -0 "$pid"
    if curl --noproxy '*' -fs "http://127.0.0.1:$VISION_PORT/health" >/dev/null; then break; fi
    sleep 1
done
kill -0 "$pid"
curl --noproxy '*' -fs "http://127.0.0.1:$VISION_PORT/health" >/dev/null
for input in questions transfer-input; do
    "$out/run" both "$out/../$input.jsonl" "$out/$input.jsonl" "$revision" 0 Evaluation/INTERPRETATION_V2.md
done
