#!/usr/bin/env bash
set -euo pipefail

# Compress JPG/JPEG/PNG images in-place.
# Uses macOS `sips` for resizing/re-encoding and `pngquant` (if installed) for PNG optimization.

ROOT_DIR="${1:-.}"
MAX_DIM="${MAX_DIM:-1920}"
JPEG_QUALITY="${JPEG_QUALITY:-72}"
PNG_QUALITY="${PNG_QUALITY:-65-82}"

if ! command -v sips >/dev/null 2>&1; then
  echo "Error: sips is required but not found."
  exit 1
fi

have_pngquant=0
if command -v pngquant >/dev/null 2>&1; then
  have_pngquant=1
fi

total_before=0
total_after=0
processed=0
shrunk=0

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

echo "Compressing images under: $ROOT_DIR"
echo "MAX_DIM=$MAX_DIM JPEG_QUALITY=$JPEG_QUALITY PNG_QUALITY=$PNG_QUALITY pngquant=$have_pngquant"

while IFS= read -r -d '' file; do
  processed=$((processed + 1))
  before="$(stat -f%z "$file")"
  total_before=$((total_before + before))

  ext="${file##*.}"
  ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"

  tmp_a="$tmpdir/a.$ext"
  tmp_b="$tmpdir/b.$ext"
  rm -f "$tmp_a" "$tmp_b"

  case "$ext" in
    jpg|jpeg)
      sips -s format jpeg -s formatOptions "$JPEG_QUALITY" -Z "$MAX_DIM" "$file" --out "$tmp_a" >/dev/null
      if [ -s "$tmp_a" ]; then
        after="$(stat -f%z "$tmp_a")"
        if [ "$after" -lt "$before" ]; then
          mv "$tmp_a" "$file"
          shrunk=$((shrunk + 1))
          total_after=$((total_after + after))
        else
          total_after=$((total_after + before))
        fi
      else
        total_after=$((total_after + before))
      fi
      ;;
    png)
      # First resize/strip metadata with sips
      sips -s format png -Z "$MAX_DIM" "$file" --out "$tmp_a" >/dev/null
      candidate="$tmp_a"

      # Optional second pass with pngquant if available
      if [ "$have_pngquant" -eq 1 ]; then
        if pngquant --quality="$PNG_QUALITY" --speed 1 --force --output "$tmp_b" -- "$tmp_a" >/dev/null 2>&1; then
          candidate="$tmp_b"
        fi
      fi

      if [ -s "$candidate" ]; then
        after="$(stat -f%z "$candidate")"
        if [ "$after" -lt "$before" ]; then
          mv "$candidate" "$file"
          shrunk=$((shrunk + 1))
          total_after=$((total_after + after))
        else
          total_after=$((total_after + before))
        fi
      else
        total_after=$((total_after + before))
      fi
      ;;
    *)
      total_after=$((total_after + before))
      ;;
  esac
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
