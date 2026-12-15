#!/usr/bin/env bash
# Run functional ssconvert CSV -> Gnumeric/XLSX -> CSV round-trip smoke test on PATH.
set -euo pipefail

command -v ssconvert >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/input.csv" <<'EOF'
name,value
alpha,10
beta,20
EOF

ssconvert "$tmp/input.csv" "$tmp/book.gnumeric" >/dev/null
if [ ! -s "$tmp/book.gnumeric" ]; then
  echo "Expected non-empty Gnumeric workbook missing: book.gnumeric" >&2
  exit 1
fi

ssconvert --export-type=Gnumeric_stf:stf_csv "$tmp/book.gnumeric" "$tmp/gnumeric-roundtrip.csv" >/dev/null
grep -Fq 'alpha,10' "$tmp/gnumeric-roundtrip.csv"
grep -Fq 'beta,20' "$tmp/gnumeric-roundtrip.csv"

ssconvert "$tmp/input.csv" "$tmp/book.xlsx" >/dev/null
if [ ! -s "$tmp/book.xlsx" ]; then
  echo "Expected non-empty Excel workbook missing: book.xlsx" >&2
  exit 1
fi

ssconvert --export-type=Gnumeric_stf:stf_csv "$tmp/book.xlsx" "$tmp/xlsx-roundtrip.csv" >/dev/null
grep -Fq 'alpha,10' "$tmp/xlsx-roundtrip.csv"
grep -Fq 'beta,20' "$tmp/xlsx-roundtrip.csv"
