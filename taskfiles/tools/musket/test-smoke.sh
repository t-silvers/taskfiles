#!/usr/bin/env bash
# Run offline Musket k-mer error-correction smoke test on synthetic FASTQ reads.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

truth='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGA'
erred='AAGCCCAATAAACCACTCTGACTGGCCGACTAGGGATATAGGCAACGACATGTGCGGCGA'
qual='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

i=1
while [ "$i" -le 25 ]; do
  printf '@read_%s\n%s\n+\n%s\n' "$i" "$truth" "$qual"
  i=$((i + 1))
done >"$tmp/reads.fq"
printf '@err_read\n%s\n+\n%s\n' "$erred" "$qual" >>"$tmp/reads.fq"

musket -k 15 1000 -p 2 -minmulti 5 -inorder -o "$tmp/corrected.fq" "$tmp/reads.fq" 2>/dev/null

test -s "$tmp/corrected.fq"
corrected_seq=$(awk '$0 == "@err_read" { getline; print; exit }' "$tmp/corrected.fq")
test "$corrected_seq" = "$truth"
