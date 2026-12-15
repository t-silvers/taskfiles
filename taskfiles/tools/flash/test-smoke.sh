#!/usr/bin/env bash
# Run functional FLASH paired-end read merging smoke test on PATH.
set -euo pipefail

command -v flash >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

tpl='ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCG'
r1='ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTA'
r2='CGATCGACTAGCATGCATGCTAGCTACGATCGATGCTAGC'
qual='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

printf '@pair1/1\n%s\n+\n%s\n' "$r1" "$qual" >"$tmp/r1.fq"
printf '@pair1/2\n%s\n+\n%s\n' "$r2" "$qual" >"$tmp/r2.fq"

flash -q -t 1 -m 10 -M 40 -d "$tmp" -o merged "$tmp/r1.fq" "$tmp/r2.fq"

out_fq="$tmp/merged.extendedFrags.fastq"
if [ ! -s "$out_fq" ]; then
  echo "Expected non-empty FLASH merged output missing: $out_fq" >&2
  exit 1
fi

grep -qxF "$tpl" "$out_fq"
