#!/usr/bin/env bash
# Test achievement notification display rules without engine dependencies.
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/backend"
cp source/backend/AchievementPopupStyle.hx "$work/backend/"
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main AchievementPopupStyleSpec --interp
