#!/usr/bin/env bash
# Runs every GUT test headless, prints TESTS_RUN=<n>, and fails if fewer tests ran than
# tests/EXPECTED_TESTS says (GDD §8b: a test file that silently stops loading must fail CI).
#   GODOT=/path/to/godot tests/run_tests.sh
# When you add tests, raise the number in tests/EXPECTED_TESTS.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
EXPECTED="$(tr -d '[:space:]' < tests/EXPECTED_TESTS)"

# The first import of a fresh checkout sometimes crashes on CI (Godot aborts mid-import and the
# audio files stay unimported). Godot picks up where it left off, so try again a few times.
for try in 1 2 3; do
  if "$GODOT" --headless --path . --import > /dev/null 2>&1; then break; fi
  echo "Import try $try crashed, trying again"
done
out="$("$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json 2>&1)"
code=$?
echo "$out"
ran="$(echo "$out" | sed 's/\x1b\[[0-9;]*m//g' | sed -n 's/^Tests[[:space:]]*\([0-9][0-9]*\).*/\1/p' | tail -1)"
ran="${ran:-0}"
echo "TESTS_RUN=$ran (expected at least $EXPECTED)"
if echo "$out" | grep -q "SCRIPT ERROR"; then
  echo "FAIL: a script did not compile"
  exit 1
fi
if [ "$ran" -lt "$EXPECTED" ]; then
  echo "FAIL: fewer tests ran than expected"
  exit 1
fi
exit $code
