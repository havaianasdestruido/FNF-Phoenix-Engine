#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/play/objects"
cp source/play/objects/PopupLines.hx "$work/play/objects/"
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main PopupLinesSpec --interp
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main PopupLinesSpec -js "$work/popup.js"
node "$work/popup.js"
