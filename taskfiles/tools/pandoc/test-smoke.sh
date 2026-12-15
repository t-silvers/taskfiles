#!/usr/bin/env bash
# Offline Pandoc smoke test exercising Markdown-to-HTML, standalone file output, and format listing.
set -euo pipefail

command -v pandoc >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample.md" <<'EOF'
---
title: Pandoc Smoke Test
---

# Heading One

Paragraph with **bold** text and `code`.
EOF

pandoc --from markdown --to html --standalone --output "$tmp/sample.html" "$tmp/sample.md"

if [ ! -s "$tmp/sample.html" ]; then
  echo "Expected non-empty HTML output at $tmp/sample.html" >&2
  exit 1
fi

if ! grep -q "<title>Pandoc Smoke Test</title>" "$tmp/sample.html" || ! grep -q "<strong>bold</strong>" "$tmp/sample.html"; then
  echo "Generated Pandoc HTML missing expected title or formatting" >&2
  exit 1
fi

formats=$(pandoc --list-output-formats)
case "$formats" in
  *html*markdown* | *markdown*html*) ;;
  *)
    echo "Unexpected pandoc --list-output-formats output" >&2
    exit 1
    ;;
esac
