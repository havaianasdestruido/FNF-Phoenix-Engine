#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/backend"
cp source/backend/SustainOpacity.hx "$work/backend/"
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main SustainOpacitySpec --interp
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main SustainOpacitySpec -js "$work/sustain.js"
node "$work/sustain.js"
