#!/usr/bin/env bash
# Run functional KmerResistance + KMA single-end and paired-end smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

gene='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTT'
gene_r1='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGC'
gene_se2='CTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTT'
gene_r2_rc='AACATTGAAGAGGACGTCTTGTTTGGTCTGGTAACACGGACGAGGTATTGTGCCTTACTGCGGCTGCTAGACTCCTTCAAATAGGTTTAG'
gene_q='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

species='TAAATGACCCATGCGTCATAAAACCTTTCTACTATATGTTCCGCAAGAATCAACAACTACATGGGCGCGTCGTGAATAACGCGACATGTGAGACGAACGGCGCGTGAATGATGCGCTTAAACAGCTCAGGAGCCAATGCCCTACGTCGCATATCCTGGCCATGGGAGGTGAAGCGAATGGTATCGATACGTAGGAGGTGT'
sp_r1='TAAATGACCCATGCGTCATAAAACCTTTCTACTATATGTTCCGCAAGAATCAACAACTACATGGGCGCGTCGTGAATAACGCGACATGTGAGACGAACGG'
sp_se2='CGCGTGAATGATGCGCTTAAACAGCTCAGGAGCCAATGCCCTACGTCGCATATCCTGGCCATGGGAGGTGAAGCGAATGGTATCGATACGTAGGAGGTGT'
sp_r2_rc='ACACCTCCTACGTATCGATACCATTCGCTTCACCTCCCATGGCCAGGATATGCGACGTAGGGCATTGGCTCCTGAGCTGTTTAAGCGCATCATTCACGCG'
sp_q='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

printf '>gene1\n%s\n' "$gene" >"$tmp/genes.fa"
printf '>species1\n%s\n' "$species" >"$tmp/species.fa"

for i in 1 2 3 4 5; do
  printf '@g_se_%s_a\n%s\n+\n%s\n' "$i" "$gene_r1" "$gene_q"
  printf '@g_se_%s_b\n%s\n+\n%s\n' "$i" "$gene_se2" "$gene_q"
  printf '@s_se_%s_a\n%s\n+\n%s\n' "$i" "$sp_r1" "$sp_q"
  printf '@s_se_%s_b\n%s\n+\n%s\n' "$i" "$sp_se2" "$sp_q"
done >"$tmp/reads_se.fq"

for i in 1 2 3 4 5; do
  printf '@g_pe_%s/1\n%s\n+\n%s\n' "$i" "$gene_r1" "$gene_q"
  printf '@s_pe_%s/1\n%s\n+\n%s\n' "$i" "$sp_r1" "$sp_q"
done >"$tmp/reads_1.fq"

for i in 1 2 3 4 5; do
  printf '@g_pe_%s/2\n%s\n+\n%s\n' "$i" "$gene_r2_rc" "$gene_q"
  printf '@s_pe_%s/2\n%s\n+\n%s\n' "$i" "$sp_r2_rc" "$sp_q"
done >"$tmp/reads_2.fq"

kma index -i "$tmp/genes.fa" -o "$tmp/templates" 2>/dev/null
kma index -i "$tmp/species.fa" -o "$tmp/species" -Sparse ATG 2>/dev/null

kmerresistance -i "$tmp/reads_se.fq" -o "$tmp/out_se" -t_db "$tmp/templates" -s_db "$tmp/species" 2>/dev/null
test -s "$tmp/out_se.KmerRes"
grep -q 'species1' "$tmp/out_se.KmerRes"
grep -q 'gene1' "$tmp/out_se.KmerRes"

kmerresistance -ipe "$tmp/reads_1.fq" "$tmp/reads_2.fq" -o "$tmp/out_pe" -t_db "$tmp/templates" -s_db "$tmp/species" 2>/dev/null
test -s "$tmp/out_pe.KmerRes"
grep -q 'species1' "$tmp/out_pe.KmerRes"
grep -q 'gene1' "$tmp/out_pe.KmerRes"
