#!/usr/bin/env bash
# Balance check: cat bots × boss bots, [runs] days per cell (default 200), optional [quota].
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tools/balance.gd -- "${1:-200}" ${2:+"$2"} 2>&1 | grep -v "^Godot Engine"
