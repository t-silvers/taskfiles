#!/usr/bin/env bash
# Run end-to-end bgzip, htsfile, and tabix smoke test via PATH htslib utilities.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

{
  printf '##fileformat=VCFv4.2\n'
  printf '#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\n'
  printf 'chr1\t100\t.\tA\tG\t50\tPASS\t.\n'
  printf 'chr2\t200\t.\tC\tT\t60\tPASS\t.\n'
} >"$tmp/variants.vcf"

bgzip -c "$tmp/variants.vcf" >"$tmp/variants.vcf.gz"
bgzip -r "$tmp/variants.vcf.gz"
test -s "$tmp/variants.vcf.gz"
test -s "$tmp/variants.vcf.gz.gzi"

info=$(htsfile "$tmp/variants.vcf.gz")
case "$info" in
  *VCF*BGZF*) ;;
  *) exit 1 ;;
esac

tabix -p vcf "$tmp/variants.vcf.gz"
test -s "$tmp/variants.vcf.gz.tbi"

hit=$(tabix "$tmp/variants.vcf.gz" chr1:90-110)
expected=$(printf 'chr1\t100\t.\tA\tG\t50\tPASS\t.')
test "$hit" = "$expected"

bgzip -dc "$tmp/variants.vcf.gz" >"$tmp/roundtrip.vcf"
cmp -s "$tmp/variants.vcf" "$tmp/roundtrip.vcf"
