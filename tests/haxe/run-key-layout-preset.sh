#!/usr/bin/env bash
# Run the dependency-free keyboard preset regression suite.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/backend"
cp source/backend/KeyLayoutPreset.hx "$test_source/backend/KeyLayoutPreset.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main KeyLayoutPresetSpec --interp
