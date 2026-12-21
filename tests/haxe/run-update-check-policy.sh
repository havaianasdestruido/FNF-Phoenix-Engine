#!/usr/bin/env bash
# Run the dependency-free GitHub update retry policy spec.
set -euo pipefail
cd "$(dirname "$0")/../.."
test_source=$(mktemp -d)
trap 'rm -rf "$test_source"' EXIT
mkdir -p "$test_source/backend"
cp source/backend/UpdateCheckPolicy.hx "$test_source/backend/UpdateCheckPolicy.hx"
"${HAXE:-haxe}" -cp "$test_source" -cp tests/haxe -main UpdateCheckPolicySpec --interp
