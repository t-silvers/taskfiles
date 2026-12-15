#!/usr/bin/env bash
# Run end-to-end VCF->BCF view, CSI index, query, and stats smoke test via PATH bcftools.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

{
  printf '##fileformat=VCFv4.2\n'
  printf '##contig=<ID=chr1,length=1000>\n'
  printf '##FORMAT=<ID=GT,Number=1,Type=String,Description="Genotype">\n'
  printf '#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tS1\n'
  printf 'chr1\t100\t.\tA\tG\t50\tPASS\t.\tGT\t0/1\n'
} >"$tmp/in.vcf"

bcftools view -Ob -o "$tmp/out.bcf" "$tmp/in.vcf"
bcftools index "$tmp/out.bcf"
test -s "$tmp/out.bcf.csi"

queried=$(bcftools query -f '%CHROM:%POS:%REF:%ALT[:%GT]\n' "$tmp/out.bcf")
test "$queried" = "chr1:100:A:G:0/1"

stats=$(bcftools stats "$tmp/out.bcf")
case "$stats" in
  *"number of SNPs:"*1*) ;;
  *) exit 1 ;;
esac
