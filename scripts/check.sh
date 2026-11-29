#!/usr/bin/env bash
# The repository's Python syntax and Node syntax check.
set -euo pipefail
cd "$(dirname "$0")/.."
PY="$(bash scripts/runtime.sh)"
"$PY" -m compileall -q main.py app cli xray_api
node --check module.mjs
node --check service.mjs
node --check src/server.mjs
echo "syntax check passed"
