#!/usr/bin/env bash
# Run offline synthetic VCFv4.2 convert and split Parquet smoke tests on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

vcf="$tmp/sample.vcf"
{
  printf '##fileformat=VCFv4.2\n'
  printf '##INFO=<ID=DP,Number=1,Type=Integer,Description="Total Depth">\n'
  printf '##FORMAT=<ID=GT,Number=1,Type=String,Description="Genotype">\n'
  printf '#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tSAMPLE1\n'
  printf 'chr1\t100\t.\tA\tG\t50\tPASS\tDP=10\tGT\t0/1\n'
  printf 'chr1\t200\t.\tC\tT\t60\tPASS\tDP=20\tGT\t1/1\n'
} >"$vcf"

check_parquet_magic() {
  local file=$1
  test -s "$file"
  local magic
  magic=$(dd if="$file" bs=4 count=1 2>/dev/null)
  test "$magic" = "PAR1"
}

single_out="$tmp/single.parquet"
vcf2parquet -i "$vcf" convert -o "$single_out"
check_parquet_magic "$single_out"

mkdir -p -- "$tmp/parts"
vcf2parquet -i "$vcf" -b 1 split -f "$tmp/parts/chunk_{}.parquet"

part_count=0
for part in "$tmp/parts"/chunk_*.parquet; do
  test -f "$part"
  check_parquet_magic "$part"
  part_count=$((part_count + 1))
done
test "$part_count" -ge 2
