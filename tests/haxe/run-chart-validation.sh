#!/usr/bin/env bash
# Run chart validation tests without the game haxelibs.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/data"
cp source/data/ChartValidation.hx "$test_source/data/ChartValidation.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main ChartValidationSpec --interp
