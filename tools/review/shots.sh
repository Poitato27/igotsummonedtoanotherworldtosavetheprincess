#!/usr/bin/env bash
# Review shots: every screen the shot scripts reach, at the sizes players use.
# Flagship lesson: judge the real game at real size (Steam Deck, 1080p, 4K), never a mock or a render.
#
#   GODOT=/path/to/godot tools/review/shots.sh <name> [sizes] [scripts]
#     name     folder name under review_out/shots/, for example main_2026-12-17 or pr41
#     sizes    comma list of deck,1080,4k (default: deck,1080,4k)
#     scripts  comma list of shot scripts in tools/dev without .gd (default: every *screens.gd)
#
# Out: review_out/shots/<name>/<size>/<script>/<shot>.png  (review_out/ is not in git and Godot skips it)
# Needs a real renderer: on Linux it runs under xvfb-run (software GL is fine, 4K is slow but works).
# On Windows run it from Git Bash; it opens a window per script.
# Each script runs with its own empty user data folder (review_out/userdata/), so it starts from default settings.
# Then: python3 tools/review/sheet.py review_out/shots/<name> [--before review_out/shots/<old name>]
set -uo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
name="${1:?usage: tools/review/shots.sh <name> [sizes] [scripts]}"
sizes="${2:-deck,1080,4k}"
scripts="${3:-}"
if [ -z "$scripts" ]; then
  scripts="$(cd tools/dev && ls *screens.gd | sed 's/\.gd$//' | paste -sd, -)"
fi

mkdir -p review_out
touch review_out/.gdignore

run() {
  if command -v xvfb-run > /dev/null; then
    xvfb-run -a -s "-screen 0 $1x24" "${@:2}"
  else
    "${@:2}"
  fi
}

fail=0
IFS=, read -ra size_list <<< "$sizes"
IFS=, read -ra script_list <<< "$scripts"
for s in "${size_list[@]}"; do
  case "$s" in
    deck) res=1280x800 ;;
    1080) res=1920x1080 ;;
    4k)   res=3840x2160 ;;
    *x*)  res="$s" ;;
    *) echo "unknown size $s (use deck, 1080, 4k or WxH)"; exit 2 ;;
  esac
  for sc in "${script_list[@]}"; do
    out="review_out/shots/$name/$s/$sc"
    mkdir -p "$out"
    echo "== $s ($res) $sc"
    # Fresh user data for every script: a shot run never touches your real settings, saves or playtest
    # logs, and never sees what an earlier script changed (settings_screens remaps keys and saves them).
    ud="$PWD/review_out/userdata/$name/$s/$sc"
    rm -rf "$ud"; mkdir -p "$ud"
    log="$(XDG_DATA_HOME="$ud" APPDATA="$ud" run "$res" "$GODOT" --path . --rendering-driver opengl3 --resolution "$res" -s "tools/dev/$sc.gd" -- "out=$out" 2>&1)"
    n="$(ls "$out"/*.png 2>/dev/null | wc -l)"
    echo "   $n shots"
    if echo "$log" | grep -q "SCRIPT ERROR"; then
      echo "$log" | grep -A3 "SCRIPT ERROR" | head -20
      fail=1
    fi
    if [ "$n" -eq 0 ]; then fail=1; fi
  done
done
echo "Shots in review_out/shots/$name"
exit $fail
