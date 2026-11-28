#!/usr/bin/env bash
# Regression spec for the Flash/AIR draw-order blinking fix in
# source/source-haxelib-patches/flixel/group/FlxGroup.hx and PlayState
# per-frame note/popup sorting. Compiles the real patched FlxGroup against
# minimal stubs so it runs cleanly in CI without game haxelibs.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/flixel/group"
cp "$root/source/source-haxelib-patches/flixel/group/FlxGroup.hx" "$work/flixel/group/FlxGroup.hx"
cp -R "$root/tests/haxe/stubs/flash-group-draw/." "$work/"

haxe_bin="${HAXE:-haxe}"
cd "$root"
"$haxe_bin" -cp "$work" -cp "$root/tests/haxe" -main FlashGroupDrawOrderSpec --interp
# Verify the `#if (flash || air)` branch in the real FlxGroup patch compiles for Flash too.
"$haxe_bin" -cp "$work" -cp "$root/tests/haxe" -main FlashGroupDrawOrderSpec -swf "$work/flash-check.swf"
echo "Flash target compilation check: PASS"
