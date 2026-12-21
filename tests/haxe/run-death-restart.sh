#!/usr/bin/env bash
# Run the dependency-free game-over restart input regression suite.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/backend"
cp source/backend/DeathRestartInput.hx "$test_source/backend/DeathRestartInput.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main DeathRestartInputSpec --interp
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main DeathRestartInputSpec -js "$test_source/death-restart.js"
node "$test_source/death-restart.js"
