#!/usr/bin/env bash
# Run functional GATK ValidateSamFile and CountReads smoke test on PATH.
set -euo pipefail

command -v gatk >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

{
  printf '@HD\tVN:1.6\tSO:coordinate\n'
  printf '@SQ\tSN:chr1\tLN:100\n'
  printf '@RG\tID:rg1\tSM:sample1\tPL:ILLUMINA\n'
  printf 'read1\t0\tchr1\t1\t60\t20M\t*\t0\t0\tACGTACGTACGTACGTACGT\tIIIIIIIIIIIIIIIIIIII\tRG:Z:rg1\n'
  printf 'read2\t0\tchr1\t11\t60\t20M\t*\t0\t0\tTGCATGCATGCATGCATGCA\tIIIIIIIIIIIIIIIIIIII\tRG:Z:rg1\n'
} >"$tmp/in.sam"

val_out=$(gatk ValidateSamFile -I "$tmp/in.sam" --MODE SUMMARY --TMP_DIR "$tmp" 2>&1)
case "$val_out" in
  *"No errors found"*) ;;
  *)
    echo "Unexpected GATK ValidateSamFile output:" >&2
    printf '%s\n' "$val_out" >&2
    exit 1
    ;;
esac

count_out=$(gatk CountReads -I "$tmp/in.sam" --tmp-dir "$tmp")
case "$count_out" in
  *2*) ;;
  *)
    echo "Unexpected GATK CountReads output: $count_out" >&2
    exit 1
    ;;
esac
