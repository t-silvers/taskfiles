#!/usr/bin/env bash
# Run headless FigTree Newick-to-SVG rendering smoke test on PATH.
set -euo pipefail

command -v figtree >/dev/null
command -v java >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/test.nwk" <<'EOF'
((A:0.1,B:0.2):0.3,(C:0.4,D:0.5):0.6);
EOF

JAVA_TOOL_OPTIONS="-Djava.awt.headless=true" \
  figtree -graphic SVG -width 400 -height 300 "$tmp/test.nwk" "$tmp/out.svg" >/dev/null

if [ ! -s "$tmp/out.svg" ]; then
  echo "Expected non-empty FigTree SVG output missing: $tmp/out.svg" >&2
  exit 1
fi

if ! grep -q '<svg' "$tmp/out.svg"; then
  echo "FigTree output does not contain an <svg> root element" >&2
  exit 1
fi
