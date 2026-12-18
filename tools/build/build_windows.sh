#!/usr/bin/env bash
# Exports the game for Windows: builds/<name>/Summoned.exe (pck embedded) and builds/<name>.zip.
#   GODOT=/path/to/godot tools/build/build_windows.sh [name]      (name defaults to date-time + commit)
# Installs the Godot 4.8 export templates into ~/.local/share/godot/export_templates/4.8.stable
# the first time (about 1 GB download).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
VERSION="4.8.stable"
TPL_URL="https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
TPL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VERSION"
NAME="${1:-$(date +%Y%m%d-%H%M)-$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo local)}"
OUT="$ROOT/builds/$NAME"

if [ ! -f "$TPL_DIR/windows_release_x86_64.exe" ]; then
  echo "Getting the Godot $VERSION export templates..."
  tmp="$(mktemp -d)"
  curl -sSL --fail --retry 5 --retry-delay 5 -o "$tmp/templates.tpz" "$TPL_URL"
  mkdir -p "$tmp/x" "$TPL_DIR"
  (cd "$tmp/x" && unzip -q "$tmp/templates.tpz" 'templates/windows_*' 'templates/version.txt')
  cp "$tmp/x/templates/"* "$TPL_DIR/"
  rm -rf "$tmp"
fi

mkdir -p "$OUT"
cd "$ROOT/game"
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
if ! "$GODOT" --headless --path . --export-release "Windows Desktop" "$OUT/Summoned.exe" > "$ROOT/builds/$NAME.log" 2>&1 \
    || [ ! -s "$OUT/Summoned.exe" ]; then
  tail -40 "$ROOT/builds/$NAME.log"
  echo "Export failed (log: builds/$NAME.log)"
  exit 1
fi
rm -f "$ROOT/builds/$NAME.zip"
(cd "$ROOT/builds" && if command -v zip > /dev/null; then zip -qr "$NAME.zip" "$NAME"; else python3 -m zipfile -c "$NAME.zip" "$NAME"; fi)
echo "Built $OUT/Summoned.exe"
echo "Zip:  $ROOT/builds/$NAME.zip"
