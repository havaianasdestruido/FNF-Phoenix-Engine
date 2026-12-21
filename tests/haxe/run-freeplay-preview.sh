#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/backend"
cp source/backend/FreeplayPreviewTiming.hx "$work/backend/"
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main FreeplayPreviewTimingSpec --interp
