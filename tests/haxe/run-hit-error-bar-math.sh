#!/usr/bin/env bash
# Run the dependency-free hit timing marker mapping spec.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/backend"
cp source/backend/HitErrorBarMath.hx "$test_source/backend/HitErrorBarMath.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main HitErrorBarMathSpec --interp
