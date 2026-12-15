#!/usr/bin/env bash
# Run functional Ghostscript PDF creation, compression, and PNG rasterization smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample.ps" <<'EOF'
%!PS
/Helvetica findfont 14 scalefont setfont
72 720 moveto
(Ghostscript smoke test) show
showpage
EOF

gs -sDEVICE=pdfwrite -dNOPAUSE -dQUIET -dBATCH -sOutputFile="$tmp/raw.pdf" -f "$tmp/sample.ps"
test -s "$tmp/raw.pdf"

gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dPDFSETTINGS=/ebook -dNOPAUSE -dQUIET -dBATCH \
  -sOutputFile="$tmp/compressed.pdf" -f "$tmp/raw.pdf"
test -s "$tmp/compressed.pdf"

gs -sDEVICE=png16m -r72 -dNOPAUSE -dQUIET -dBATCH -sOutputFile="$tmp/page.png" -f "$tmp/compressed.pdf"
test -s "$tmp/page.png"
