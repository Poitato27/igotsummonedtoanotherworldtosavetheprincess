#!/usr/bin/env bash
# Runs one big test run on all cores: tools/sim/run_parts.sh <name> <cores> <run_sim args...>
# Writes docs/m2b/data/<name>.csv (the parts joined, one header).
set -euo pipefail
cd "$(dirname "$0")/../.."
name="$1"; cores="$2"; shift 2
GODOT="${GODOT:-godot}"
tmp="$(mktemp -d)"
for ((p = 0; p < cores; p++)); do
  "$GODOT" --headless --path . --script res://tests/sim/run_sim.gd -- "$@" "part=$p/$cores" "out=$tmp/$p.csv" > "$tmp/$p.log" 2>&1 &
done
wait
out_dir="${SIM_OUT:-docs/m2b/data}"; mkdir -p "$out_dir"
head -1 "$tmp/0.csv" > "$out_dir/$name.csv"
for ((p = 0; p < cores; p++)); do tail -n +2 "$tmp/$p.csv" >> "$out_dir/$name.csv"; done
echo "$name: $(($(wc -l < "$out_dir/$name.csv") - 1)) rows"
rm -rf "$tmp"
