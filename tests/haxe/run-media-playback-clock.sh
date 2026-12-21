#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/backend"
cp source/backend/MediaPlaybackClock.hx "$work/backend/"
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main MediaPlaybackClockSpec --interp
