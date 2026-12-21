#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
haxe -cp tests/haxe -main AchievementScriptParitySpec --interp
