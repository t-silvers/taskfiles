#!/usr/bin/env bash
# Run functional minimap2 indexing and PAF/SAM alignment smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ref='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTTTAAATGACCCTCTCGTCATA'
query='ACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCG'

printf '>ref1\n%s\n' "$ref" >"$tmp/ref.fa"
printf '>q1\n%s\n' "$query" >"$tmp/query.fa"

minimap2 -t 1 -d "$tmp/ref.mmi" "$tmp/ref.fa" 2>/dev/null
test -s "$tmp/ref.mmi"

minimap2 -t 1 "$tmp/ref.mmi" "$tmp/query.fa" >"$tmp/aln.paf" 2>/dev/null
test -s "$tmp/aln.paf"
grep -qE '^q1[[:space:]]+100[[:space:]]+0[[:space:]]+100[[:space:]]+\+[[:space:]]+ref1[[:space:]]+200[[:space:]]+20[[:space:]]+120[[:space:]]' "$tmp/aln.paf"

minimap2 -a -t 1 "$tmp/ref.mmi" "$tmp/query.fa" >"$tmp/aln.sam" 2>/dev/null
test -s "$tmp/aln.sam"
grep -qE '^q1[[:space:]]+0[[:space:]]+ref1[[:space:]]+21[[:space:]]+[0-9]+[[:space:]]+100M[[:space:]]' "$tmp/aln.sam"
