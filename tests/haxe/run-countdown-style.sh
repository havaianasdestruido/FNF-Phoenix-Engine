#!/usr/bin/env bash
# Run the dependency-free countdown style regression suite.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/backend"
cp source/backend/CountdownStyle.hx "$test_source/backend/CountdownStyle.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main CountdownStyleSpec --interp
