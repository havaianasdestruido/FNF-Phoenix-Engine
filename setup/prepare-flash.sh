#!/usr/bin/env bash
# Prepare the Flash build dependencies and MP3 assets on Linux, macOS or Git Bash.
# Windows users can instead run prepare-flash.ps1 or prepare-flash.bat.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

install_libs=1
convert_audio=1
for arg in "$@"; do
  case "$arg" in
    --skip-libs) install_libs=0 ;;
    --skip-audio) convert_audio=0 ;;
    --help|-h)
      echo "Usage: bash setup/prepare-flash.sh [--skip-libs] [--skip-audio]"
      echo "Install pinned Flash haxelibs and convert Ogg assets to MP3."
      echo "JOBS, FORCE and BITRATE configure the audio converter."
      exit 0 ;;
    *) echo "Unknown option: $arg (see --help)" >&2; exit 2 ;;
  esac
done

missing=0
for tool in git haxe haxelib neko; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Missing required command: $tool" >&2
    missing=1
  fi
done
if [ "$convert_audio" -eq 1 ] && ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Missing required command: ffmpeg (must include libmp3lame)" >&2
  missing=1
fi
if [ "$missing" -ne 0 ]; then
  cat >&2 <<'HELP'
Install Git, Haxe (CI uses 4.3.7, including Neko), and FFmpeg, then reopen
this terminal so they are on PATH. See https://haxe.org/download/ and
https://git-scm.com/downloads. On macOS Homebrew provides haxe and ffmpeg;
on Linux use your distribution's packages. Windows users can use Git for
Windows, the Haxe installer, and an FFmpeg build with libmp3lame.
HELP
  exit 1
fi

if ! haxelib config >/dev/null 2>&1; then
  echo "Haxelib is not configured. Run 'haxelib setup' and retry." >&2
  exit 1
fi
if [ "$convert_audio" -eq 1 ]; then
  # Don't use grep -q here: with pipefail, early exit can give FFmpeg SIGPIPE.
  if ! ffmpeg -hide_banner -encoders 2>/dev/null | grep 'libmp3lame' >/dev/null; then
    echo "FFmpeg must have the libmp3lame encoder enabled." >&2
    exit 1
  fi
fi

echo "Haxe version: $(haxe --version) (project CI uses 4.3.7)"
if [ "$install_libs" -eq 1 ]; then
  echo "Installing the pinned Flash haxelibs (this changes active haxelib versions)..."
  echo "Haxelib confirmations are accepted automatically; existing Git library checkouts may be overwritten."
  # Keep these versions in sync with hmm.json and the OS setup scripts.
  # --quiet only reduces output; --always suppresses overwrite confirmations.
  haxelib git lime https://github.com/JS-Engine-things/lime-8.1.2 45816ca456764761cbea8d3cc57701a592f892f1 --quiet --always
  haxelib git openfl https://github.com/JS-Engine-things/openfl f2158f144bd77c950fb965939ea9bece48e45962 --quiet --always
  haxelib git flixel https://github.com/JS-Engine-things/flixel-JS-Engine baa47998542eab29f4a9cc02a0283d6120d6b1ef --quiet --always
  haxelib install flixel-addons 3.2.3 --quiet --always
  haxelib install flixel-ui 2.6.0 --quiet --always
  haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e --quiet --always
  haxelib git funkin.vis https://github.com/JS-Engine-things/funkVis-FrequencyFixed badf0368f0035d0d7bab6529fcbc1ca22e47d31a --quiet --always
  haxelib git grig.audio https://github.com/JS-Engine-things/grig.audio eb5cad389e6110af6767457a62b9a80af2507826 --quiet --always
  haxelib git tjson https://github.com/moxie-coder/tjson 7e2b6540bee6c3d94cd3b957453ffb1e3e438c59 --quiet --always
  haxelib install hxp --quiet --always
fi

# Verify even with --skip-libs; do not proceed with missing dependencies.
for lib in lime openfl flixel flixel-addons flixel-ui flxanimate funkin.vis grig.audio tjson hxp; do
  if ! haxelib path "$lib" >/dev/null 2>&1; then
    echo "Haxelib dependency '$lib' is missing or incomplete. Run without --skip-libs or inspect 'haxelib path $lib'." >&2
    exit 1
  fi
done

if [ "$convert_audio" -eq 1 ]; then
  bash "$REPO_ROOT/setup/convert-audio-for-flash.sh"
fi

echo "Flash preparation complete. From the project root, build with:"
echo "  haxelib run lime build flash"
