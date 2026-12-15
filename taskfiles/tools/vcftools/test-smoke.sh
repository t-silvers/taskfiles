#!/usr/bin/env bash
# Run offline allele frequency and VCF recoding smoke test via PATH vcftools.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

{
  printf '##fileformat=VCFv4.2\n'
  printf '##FORMAT=<ID=GT,Number=1,Type=String,Description="Genotype">\n'
  printf '#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tS1\tS2\n'
  printf 'chr1\t100\t.\tA\tG\t50\tPASS\t.\tGT\t0/1\t1/1\n'
  printf 'chr1\t200\t.\tC\tT\t10\tPASS\t.\tGT\t0/0\t0/1\n'
} >"$tmp/in.vcf"

vcftools --vcf "$tmp/in.vcf" --freq --out "$tmp/freq" >/dev/null 2>&1
test -s "$tmp/freq.frq"

vcftools --vcf "$tmp/in.vcf" --minQ 30 --recode --out "$tmp/filt" >/dev/null 2>&1
test -s "$tmp/filt.recode.vcf"

kept=$(awk '!/^#/ { count++ } END { print count + 0 }' "$tmp/filt.recode.vcf")
if [ "$kept" -ne 1 ]; then
  echo "Expected 1 recoded variant with QUAL >= 30, got $kept" >&2
  exit 1
fi
