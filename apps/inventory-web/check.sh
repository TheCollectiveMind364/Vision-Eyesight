#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export NODE_PATH="${NODE_PATH:-$PWD/../InventoryBots/Lab/node_modules}"
node --check public/app.mjs
node tests/math.mjs
node tests/isolation.cjs
node tests/release.cjs
