#!/usr/bin/env bash
# Run functional makeblastdb + blastn smoke test using binaries on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

seq='ATGCTAGCTAGTCGATCGATCGATGCTAGCATCGATCGATCGTAGCTAGCTAGCATGCAT'
printf '>ref1\n%s\n' "$seq" >"$tmp/ref.fa"
printf '>q1\n%s\n' "$seq" >"$tmp/query.fa"

makeblastdb -in "$tmp/ref.fa" -dbtype nucl -out "$tmp/refdb" >/dev/null
out=$(blastn -query "$tmp/query.fa" -db "$tmp/refdb" -dust no -outfmt 6)

case "$out" in
  q1*ref1*100.000*) ;;
  *)
    echo "Unexpected blastn smoke output: $out" >&2
    exit 1
    ;;
esac
