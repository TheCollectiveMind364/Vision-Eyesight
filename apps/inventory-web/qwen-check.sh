#!/usr/bin/env bash
# Synthetic practice only. Never accept remote commands or inventory records.
set -euo pipefail
cd "$(dirname "$0")"
weights="${1:-$HOME/.ollama/models/blobs/sha256-5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6}"
if [[ ! -f "$weights" ]]; then
  echo 'Install Ollama for Mac and run ollama pull qwen2.5:3b, or pass an exact GGUF path.' >&2
  exit 1
fi
weights="$(cd "$(dirname "$weights")" && pwd)/$(basename "$weights")"
dir=$(mktemp -d)
echo "Results directory: $dir"
head -2 public/counter.jsonl > "$dir/questions.jsonl"
cd ../InventoryBots
bash Evaluation/V2/cpu-run.sh "$weights" "$dir/questions.jsonl" "$dir/check" 0 both
cat "$dir/check/both.jsonl"
