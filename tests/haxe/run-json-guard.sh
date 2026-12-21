#!/usr/bin/env bash
# Run safe JSON parsing checks without game haxelibs.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/backend"
cp source/backend/JsonGuard.hx "$test_source/backend/JsonGuard.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main JsonGuardSpec --interp
