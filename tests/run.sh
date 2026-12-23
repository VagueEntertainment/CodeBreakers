#!/usr/bin/env bash
# CodeBreakers' headless tests in a throwaway copy of the project (its own user dir). No server.
#   GODOT=/path/to/godot tests/run.sh
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
# The copy brings the project's import cache along, so only what changed is imported
WORK=$(mktemp -d -t codebreakers-test.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
rsync -a --exclude .git --exclude legacy-qt "$HERE/" "$WORK/"
sed -i 's/^config\/name=.*/config\/name="codebreakers-test"/' "$WORK/project.godot"
(cd "$WORK" && timeout 300 "$GODOT" --headless --import --path . >/dev/null 2>&1 || true)
out=$(cd "$WORK" && timeout 300 "$GODOT" --headless --path . -s tests/game_test.gd 2>&1 || true)
grep -E "^(PASS|FAIL|SUMMARY)|SCRIPT ERROR|Failed loading resource" <<<"$out" || true
if grep -qE "^FAIL|SCRIPT ERROR|Failed loading resource" <<<"$out" || ! grep -q "^SUMMARY" <<<"$out"; then exit 1; fi
