#!/usr/bin/env bash
# CodeBreakers' screens as PNGs, in a virtual display: to see a change. No server.
#   GODOT=/path/to/godot tests/screens.sh [OUT]
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
OUT=${1:-$HOME/Videos/codebreakers-screens-$(date +%Y-%m-%d-%H%M)}
WORK=$(mktemp -d -t codebreakers-screens.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT"
rsync -a --exclude .git --exclude .godot --exclude legacy-qt "$HERE/" "$WORK/"
(cd "$WORK" && timeout 300 "$GODOT" --headless --import --path . >/dev/null 2>&1 || true)
(cd "$WORK" && OUT=$OUT timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/screens.gd 2>&1) \
	| grep -E '^(PASS|FAIL|SUMMARY)|SCRIPT ERROR' || true
echo "Screens in $OUT"
