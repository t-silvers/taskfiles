#!/usr/bin/env bash
# Run functional kma index and single-end/paired-end kma alignment smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

template='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTT'
r1='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGC'
se2='CTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTT'
r2_rc='AACATTGAAGAGGACGTCTTGTTTGGTCTGGTAACACGGACGAGGTATTGTGCCTTACTGCGGCTGCTAGACTCCTTCAAATAGGTTTAG'
qual='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

printf '>template1\n%s\n' "$template" >"$tmp/templates.fa"

for i in 1 2 3 4 5; do
  printf '@se_%s_a\n%s\n+\n%s\n' "$i" "$r1" "$qual"
  printf '@se_%s_b\n%s\n+\n%s\n' "$i" "$se2" "$qual"
done >"$tmp/reads_se.fq"

for i in 1 2 3 4 5; do
  printf '@pe_%s/1\n%s\n+\n%s\n' "$i" "$r1" "$qual"
done >"$tmp/reads_1.fq"

for i in 1 2 3 4 5; do
  printf '@pe_%s/2\n%s\n+\n%s\n' "$i" "$r2_rc" "$qual"
done >"$tmp/reads_2.fq"

kma index -i "$tmp/templates.fa" -o "$tmp/db" 2>/dev/null
test -s "$tmp/db.comp.b"
test -s "$tmp/db.name"

kma -i "$tmp/reads_se.fq" -o "$tmp/out_se" -t_db "$tmp/db" 2>/dev/null
test -s "$tmp/out_se.res"
grep -q 'template1' "$tmp/out_se.res"

kma -ipe "$tmp/reads_1.fq" "$tmp/reads_2.fq" -o "$tmp/out_pe" -t_db "$tmp/db" 2>/dev/null
test -s "$tmp/out_pe.res"
grep -q 'template1' "$tmp/out_pe.res"
