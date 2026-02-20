#!/usr/bin/env bash
set -euo pipefail

# High-quality lossy image compression using ffmpeg.
# - JPEG/JPG: re-encode with high visual quality and optional downscale.
# - PNG: palette-based quantization (lossy) with transparency preservation.
#
# Usage:
#   ./ffmpeg_compress_images.sh [root_dir]
# Env overrides:
#   MAX_DIM=1600 JPEG_Q=3 PNG_COLORS=256 ./ffmpeg_compress_images.sh .

ROOT_DIR="${1:-.}"
MAX_DIM="${MAX_DIM:-1600}"
JPEG_Q="${JPEG_Q:-3}"          # Lower is better quality (2-5 is visually high quality)
PNG_COLORS="${PNG_COLORS:-256}" # 64-256; higher = better quality

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Error: ffmpeg not found."
  exit 1
fi

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

total_before=0
total_after=0
processed=0
shrunk=0

scale_expr="scale='if(gt(iw,${MAX_DIM}),${MAX_DIM},iw)':'if(gt(ih,${MAX_DIM}),${MAX_DIM},ih)':force_original_aspect_ratio=decrease:flags=lanczos"

echo "Compressing images under: $ROOT_DIR"
echo "MAX_DIM=$MAX_DIM JPEG_Q=$JPEG_Q PNG_COLORS=$PNG_COLORS"

while IFS= read -r -d '' file; do
  processed=$((processed + 1))
  before="$(stat -f%z "$file")"
  total_before=$((total_before + before))

  ext="${file##*.}"
  ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
  out="$tmpdir/out.$ext"
  rm -f "$out"

  case "$ext" in
    jpg|jpeg)
      ffmpeg -hide_banner -loglevel error -y \
        -i "$file" \
        -vf "$scale_expr" \
        -q:v "$JPEG_Q" \
        -pix_fmt yuvj420p \
        -map_metadata -1 \
        -frames:v 1 \
        "$out"
      ;;
    png)
      palette="$tmpdir/palette.png"
      rm -f "$palette"

      ffmpeg -hide_banner -loglevel error -y \
        -i "$file" \
        -vf "${scale_expr},palettegen=max_colors=${PNG_COLORS}:reserve_transparent=on:stats_mode=single" \
        -frames:v 1 \
        "$palette"

      ffmpeg -hide_banner -loglevel error -y \
        -i "$file" \
        -i "$palette" \
        -lavfi "${scale_expr}[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle" \
        -compression_level 9 \
        -map_metadata -1 \
        -frames:v 1 \
        "$out"
      ;;
    *)
      total_after=$((total_after + before))
      continue
      ;;
  esac

  if [ -s "$out" ]; then
    after="$(stat -f%z "$out")"
    if [ "$after" -lt "$before" ]; then
      mv "$out" "$file"
      total_after=$((total_after + after))
      shrunk=$((shrunk + 1))
    else
      total_after=$((total_after + before))
    fi
  else
    total_after=$((total_after + before))
  fi
done < <(find "$ROOT_DIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) -print0)

saved=$((total_before - total_after))
pct="0.00"
if [ "$total_before" -gt 0 ]; then
  pct="$(awk -v s="$saved" -v t="$total_before" 'BEGIN { printf "%.2f", (s*100)/t }')"
fi

echo
echo "Processed: $processed images"
echo "Compressed: $shrunk images"
echo "Before: $total_before bytes"
echo "After:  $total_after bytes"
echo "Saved:  $saved bytes (${pct}%)"
