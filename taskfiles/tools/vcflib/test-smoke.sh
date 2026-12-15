#!/usr/bin/env bash
# Run offline VCF filtering, stream sorting, deduplication, and generator smoke tests via PATH vcflib.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

{
  printf '##fileformat=VCFv4.2\n'
  printf '##INFO=<ID=DP,Number=1,Type=Integer,Description="Total Depth">\n'
  printf '##FORMAT=<ID=GT,Number=1,Type=String,Description="Genotype">\n'
  printf '#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tS1\n'
  printf 'chr1\t200\t.\tC\tT\t60\tPASS\tDP=25\tGT\t1/1\n'
  printf 'chr1\t100\t.\tA\tG\t50\tPASS\tDP=5\tGT\t0/1\n'
  printf 'chr1\t150\t.\tG\tA\t55\tPASS\tDP=15\tGT\t0/1\n'
  printf 'chr1\t150\t.\tG\tA\t55\tPASS\tDP=15\tGT\t0/1\n'
} >"$tmp/in.vcf"

vcfstreamsort "$tmp/in.vcf" | vcfuniq | vcffilter -f "DP > 10" >"$tmp/out.vcf"

positions=$(awk '!/^#/ { printf "%s,", $2 }' "$tmp/out.vcf")
if [ "$positions" != "150,200," ]; then
  echo "Unexpected filtered/sorted/deduplicated positions: $positions" >&2
  exit 1
fi

rand_hdr=$(vcfrandom | head -n 5)
case "$rand_hdr" in
  *"##fileformat=VCF"*) ;;
  *)
    echo "Unexpected vcfrandom output header" >&2
    exit 1
    ;;
esac
