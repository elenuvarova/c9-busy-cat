#!/usr/bin/env bash
# Balance check: cat bots × boss bots, [runs] days per cell (default 200), optional [quota],
# --day=SECONDS and --cups=N.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tools/balance.gd -- "$@" 2>&1 | grep -v "^Godot Engine"
