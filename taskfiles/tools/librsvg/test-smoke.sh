#!/usr/bin/env bash
# Functional smoke test for rsvg-convert: render a minimal SVG to PNG and SVG.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/input.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">
  <rect width="16" height="16" fill="#2563eb"/>
</svg>
EOF

rsvg-convert --format png --width 32 --height 32 --output "$tmp/out.png" -- "$tmp/input.svg"
test -s "$tmp/out.png"

png_magic=$(od -An -tx1 -N4 "$tmp/out.png" | tr -d ' \n')
if [ "$png_magic" != "89504e47" ]; then
  echo "expected PNG magic header 89504e47, got $png_magic" >&2
  exit 1
fi

rsvg-convert --format svg --output "$tmp/out.svg" -- "$tmp/input.svg"
test -s "$tmp/out.svg"
svg_out=$(cat "$tmp/out.svg")
case "$svg_out" in
  *"<svg"*) ;;
  *)
    echo "expected <svg element in rendered SVG output" >&2
    exit 1
    ;;
esac
