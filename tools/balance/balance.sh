#!/usr/bin/env bash
# Plays the GDD section 13 balance tests with the bots and prints each number against its band.
#   GODOT=/path/to/godot tools/balance/balance.sh [runs] [test id]
# Default 2000 runs per test. The unit suite plays the same tests with 2 runs each (tests/unit/test_balance.gd).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
RUNS="${1:-2000}"
ONLY="${2:-}"
exec "$GODOT" --headless --path "$ROOT/game" -s "$ROOT/tools/balance/balance.gd" -- "runs=$RUNS" "only=$ONLY"
