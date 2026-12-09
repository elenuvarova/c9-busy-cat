#!/usr/bin/env bash
# Balance check: three bots play [runs] days each (default 300) with data/tuning.tres.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tools/balance.gd -- "${1:-300}" 2>&1 | grep -v "^Godot Engine"
