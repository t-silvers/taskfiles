#!/usr/bin/env bash
# Offline TinyTeX smoke test exercising tlmgr configuration and optional pdflatex PDF compilation.
set -euo pipefail

command -v tlmgr >/dev/null

options_out=$(tlmgr option show)
case "$options_out" in
  *repository* | *sys_bin*) ;;
  *)
    echo "Unexpected tlmgr option show output" >&2
    exit 1
    ;;
esac

if ! command -v pdflatex >/dev/null; then
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/smoke.tex" <<'EOF'
\documentclass{article}
\begin{document}
TinyTeX smoke test.
\end{document}
EOF

pdflatex -interaction=nonstopmode -halt-on-error -output-directory="$tmp" "$tmp/smoke.tex" >/dev/null

if [ ! -s "$tmp/smoke.pdf" ]; then
  echo "Expected non-empty PDF output at $tmp/smoke.pdf" >&2
  exit 1
fi

header=$(head -c 5 "$tmp/smoke.pdf")
if [ "$header" != "%PDF-" ]; then
  echo "Generated output at $tmp/smoke.pdf is missing %PDF- header" >&2
  exit 1
fi
