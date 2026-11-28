#!/usr/bin/env bash
# Converts every .ogg under assets/ to a sibling .mp3 (Layer III, CBR).
# lime's Flash embedder (lime/tools/FlashHelper.hx) refuses to embed .ogg as
# a flash Sound, but automatically substitutes a same-basename .mp3/.wav
# sibling when one exists next to the .ogg. Run this before `lime build flash`
# so songs and sound effects actually play inside the SWF.
#
# Usage: setup/convert-audio-for-flash.sh [assets-root]
# JOBS controls parallel conversions (default: CPU count, capped at 8).
# BITRATE overrides the default 64k; FORCE=1 replaces existing MP3 files.
#
# The generated .mp3 files are build artefacts, not source: every one of them
# has an .ogg sibling that stays the file of record, and `project.hxp` excludes
# `*.mp3` from native builds (native prefers Vorbis). They are therefore NOT
# committed - run this script before the first `lime build flash`, or let CI
# run it, and regenerate them with `FORCE=1` after re-encoding the oggs.
# Bash 3.2 (still shipped on macOS) treats empty arrays as unset under -u.
set -eo pipefail

ROOT="${1:-assets}"

# Flash needs every sound as an embedded flash Sound, and the whole
# self-contained SWF is assembled in one neko BytesBuffer with a hard
# 268435456-byte (256 MB) ceiling (neko max_string_size). At 128 kbps the
# full asset set exceeds that, so the mp3s are encoded at 64 kbps stereo:
# the whole library then fits with room to spare. Set BITRATE to override.
BITRATE="${BITRATE:-64k}"

# Prefer a system ffmpeg; fall back to the one bundled by the
# imageio-ffmpeg pip package (e.g. in /home/user/ffmpeg-venv).
FFMPEG="$(command -v ffmpeg || true)"
if [ -z "$FFMPEG" ]; then
  FFMPEG="$(/home/user/ffmpeg-venv/bin/python3 - <<'EOF' 2>/dev/null || true
try:
    import imageio_ffmpeg
    print(imageio_ffmpeg.get_ffmpeg_exe())
except Exception:
    pass
EOF
)"
fi
if [ -z "$FFMPEG" ]; then
  FFMPEG="$(python3 - <<'EOF' 2>/dev/null || true
try:
    import imageio_ffmpeg
    print(imageio_ffmpeg.get_ffmpeg_exe())
except Exception:
    pass
EOF
)"
fi
if [ -z "$FFMPEG" ]; then
  echo "ffmpeg not found. Install ffmpeg or \`pip install imageio-ffmpeg\`." >&2
  exit 1
fi

if [ ! -d "$ROOT" ]; then
  echo "Asset directory not found: $ROOT" >&2
  exit 1
fi

# Git Bash exposes NUMBER_OF_PROCESSORS, Linux uses getconf, and macOS sysctl.
if [ -z "${JOBS:-}" ]; then
  JOBS="${NUMBER_OF_PROCESSORS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1)}"
  if ! [[ "$JOBS" =~ ^[1-9][0-9]*$ ]]; then JOBS=1; fi
  if [ "$JOBS" -gt 8 ]; then JOBS=8; fi
fi
if ! [[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || [ "${#JOBS}" -gt 4 ]; then
  echo "JOBS must be a positive integer (1-9999)." >&2
  exit 1
fi

echo "Using ffmpeg: $FFMPEG (parallel conversions: $JOBS)"

# Build the file list first so a failing find cannot silently produce success.
filelist="$(mktemp)"
pids=()
cleanup() {
  local pid
  for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
  rm -f "$filelist"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
find "$ROOT" -type f -name '*.ogg' -print0 > "$filelist"

convert() (
  local ogg="$1" mp3 tmp
  mp3="${ogg%.ogg}.mp3"
  # Write beside the destination and publish only complete files. The explicit
  # output format is necessary because the temporary name does not end in mp3.
  tmp="$(mktemp "${mp3}.tmp.XXXXXXXX")" || exit 1
  trap 'rm -f "$tmp"' EXIT
  echo "converting: $ogg"
  if "$FFMPEG" -nostdin -hide_banner -loglevel error -y -threads 1 -i "$ogg" -codec:a libmp3lame -b:a "$BITRATE" -ar 44100 -threads 1 -f mp3 "$tmp"; then
    mv -f "$tmp" "$mp3"
  else
    echo "Conversion failed: $ogg" >&2
    exit 1
  fi
)

failed=0
started=0
skipped=0
while IFS= read -r -d '' ogg; do
  mp3="${ogg%.ogg}.mp3"
  if [ -f "$mp3" ] && [ "${FORCE:-0}" != "1" ]; then
    skipped=$((skipped + 1))
    continue
  fi
  convert "$ogg" &
  pids+=("$!")
  started=$((started + 1))
  # Wait for the oldest job when full. Unlike wait -n, this also works with
  # the older Bash shipped on macOS and still keeps a bounded worker pool.
  if [ "${#pids[@]}" -ge "$JOBS" ]; then
    if ! wait "${pids[0]}"; then failed=$((failed + 1)); fi
    pids=("${pids[@]:1}")
  fi
done < "$filelist"

for pid in "${pids[@]}"; do
  if ! wait "$pid"; then failed=$((failed + 1)); fi
done
pids=()
if [ "$failed" -ne 0 ]; then
  echo "Failed: $failed of $started conversions; $skipped existing MP3s skipped." >&2
  exit 1
fi
echo "Done. Converted $started files; skipped $skipped existing MP3s."
