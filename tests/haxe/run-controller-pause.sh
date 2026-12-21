#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/play/helpers"
cp source/play/helpers/ControllerPausePolicy.hx "$work/play/helpers/"
"${HAXE:-haxe}" -cp "$work" -cp tests/haxe -main ControllerPausePolicySpec --interp
