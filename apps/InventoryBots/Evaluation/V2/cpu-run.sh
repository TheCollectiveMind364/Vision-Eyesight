#!/bin/bash
# Usage from apps/InventoryBots: bash Evaluation/V2/cpu-run.sh weights.gguf questions.jsonl NEW_OUTPUT_DIR [0..5] [parser|model|both|all]
set -euo pipefail
weights=$1
questions=$2
out=$3
index=${4:-0}
mode=${5:-all}
case "$index" in [0-5]) ;; *) exit 2;; esac
case "$mode" in all|parser|model|both) ;; *) exit 2;; esac
test -z "$(git status --porcelain)" || { echo "A clean checkout is required for the manifest"; exit 1; }
revision=$(git rev-parse HEAD)
server=/Applications/Ollama.app/Contents/Resources/llama-server
export VISION_ENGINE=cpu
export VISION_WEIGHTS_SHA=$(shasum -a 256 "$weights" | cut -d' ' -f1)
test "$VISION_WEIGHTS_SHA" = 5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6 || { echo "Wrong model digest"; exit 1; }
export VISION_RUNTIME=$("$server" --version 2>&1 | grep 'version:' | head -1)
export VISION_HARDWARE=$(sysctl -n hw.model 2>/dev/null || echo unavailable)
export VISION_PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
mkdir "$out"
tmp=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$tmp/check"
"$tmp/check"
swiftc -O -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,ComposeChecks}.swift -o "$tmp/compose"
"$tmp/compose"
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Device,Local,Run}.swift -o "$tmp/run"
"$server" --device none --no-op-offload --no-kv-offload -ngl 0 -m "$weights" --alias qwen2.5:3b \
    --host 127.0.0.1 --port "$VISION_PORT" -c 2048 -np 1 -t 4 > "$tmp/server.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for ((i=0;i<60;i++)); do
    kill -0 "$pid" || { tail "$tmp/server.log"; exit 1; }
    if curl --noproxy '*' -fs "http://127.0.0.1:$VISION_PORT/health" >/dev/null; then break; fi
    sleep 1
done
kill -0 "$pid"
curl --noproxy '*' -fs "http://127.0.0.1:$VISION_PORT/health" >/dev/null
for path in parser model both; do
    if [[ "$mode" == all || "$mode" == "$path" ]]; then
        "$tmp/run" "$path" "$questions" "$out/$path.jsonl" "$revision" "$index" Evaluation/INTERPRETATION_V2.md
    fi
done
