#!/usr/bin/env bash
# CodeBreakers' screens as PNGs, in virtual displays: to see a change. No server. Its four parts run side by side.
#   GODOT=/path/to/godot [SIZE=1280x720] tests/screens.sh [OUT]
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
SIZE=${SIZE:-1280x720}
OUT=${1:-$HOME/Videos/codebreakers-screens-$(date +%Y-%m-%d-%H%M)}
# The copy brings the project's import cache along, so only what changed is imported
WORK=$(mktemp -d -t codebreakers-screens.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT"
rsync -a --exclude .git --exclude legacy-qt "$HERE/" "$WORK/"
cd "$WORK"
timeout 300 "$GODOT" --headless --import --path . >/dev/null 2>&1 || true
for part in menus standard time together; do
	PART=$part OUT=$OUT timeout 120 xvfb-run -a -s "-screen 0 ${SIZE}x24" "$GODOT" --path . --audio-driver Dummy \
		--rendering-driver opengl3 --resolution "$SIZE" -s tests/screens.gd >"$WORK/$part.log" 2>&1 &
done
wait
grep -hE '^(PASS|FAIL|SUMMARY)|SCRIPT ERROR|SHADER ERROR|^ *at: .*res://' "$WORK"/*.log || true
echo "Screens in $OUT"
