#!/usr/bin/env bash
# Run end-to-end FreeBayes SNP calling smoke test on PATH.
set -euo pipefail

command -v freebayes >/dev/null
command -v samtools >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ref='ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCG'
mut='ATGCTAGCTAGTCGATCGATGCTACCATCGATCGTAGCTAGCATGCATGCTAGTCGATCG'
qual='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

printf '>chr1\n%s\n' "$ref" >"$tmp/ref.fa"
samtools faidx "$tmp/ref.fa"

{
  printf '@HD\tVN:1.6\tSO:coordinate\n'
  printf '@SQ\tSN:chr1\tLN:60\n'
  printf '@RG\tID:rg1\tSM:sample1\tPL:ILLUMINA\n'
  for i in 1 2 3 4 5; do
    printf 'read%d\t0\tchr1\t1\t60\t60M\t*\t0\t0\t%s\t%s\tRG:Z:rg1\n' "$i" "$mut" "$qual"
  done
} >"$tmp/aln.sam"

samtools view -bS "$tmp/aln.sam" | samtools sort -o "$tmp/aln.bam"
samtools index "$tmp/aln.bam"

freebayes -f "$tmp/ref.fa" -p 1 "$tmp/aln.bam" >"$tmp/out.vcf"

grep -q '^##fileformat=VCFv4' "$tmp/out.vcf"
grep -qE '^chr1[[:space:]]+25[[:space:]]+\.[[:space:]]+G[[:space:]]+C[[:space:]]' "$tmp/out.vcf"
