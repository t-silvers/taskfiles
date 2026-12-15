#!/usr/bin/env bash
# Run offline MUMmer4 nucmer, delta-filter, show-coords, and show-snps smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

left='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGC'
right='CTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTT'

printf '>ref1\n%sA%s\n' "$left" "$right" >"$tmp/ref.fa"
printf '>qry1\n%sT%s\n' "$left" "$right" >"$tmp/qry.fa"

nucmer --prefix "$tmp/aln" "$tmp/ref.fa" "$tmp/qry.fa" 2>/dev/null
test -s "$tmp/aln.delta"

delta-filter -1 "$tmp/aln.delta" >"$tmp/aln.filt.delta"
test -s "$tmp/aln.filt.delta"

show-coords -rclT "$tmp/aln.filt.delta" >"$tmp/aln.coords"
grep -q 'ref1.*qry1' "$tmp/aln.coords"

show-snps -CT "$tmp/aln.filt.delta" >"$tmp/aln.snps"
grep -q '^91[[:space:]]A[[:space:]]T[[:space:]]91' "$tmp/aln.snps"
