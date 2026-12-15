#!/usr/bin/env bash
# Offline de novo genome assembly evaluation smoke test for QUAST on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Deterministic 100 bp sequence block repeated to produce contigs >= 400 bp.
block="ACGTACGTACGTACGTTGCATGCATGCATGCAACGTACGTACGTACGTTGCATGCATGCATGCAACGTACGTACGTACGTTGCATGCATGCATGCAACGT"
seq600="${block}${block}${block}${block}${block}${block}"
seq400="${block}${block}${block}${block}"
seq1000="${seq600}${seq400}"

printf '>contig_1\n%s\n>contig_2\n%s\n' "$seq600" "$seq400" >"$tmp/asm1.fasta"
printf '>contig_1\n%s\n' "$seq1000" >"$tmp/asm2.fasta"

quast.py \
  -o "$tmp/out" \
  --threads 1 \
  --min-contig 100 \
  --no-plots \
  --no-html \
  --no-icarus \
  "$tmp/asm1.fasta" \
  "$tmp/asm2.fasta"

test -s "$tmp/out/report.tsv"
test -s "$tmp/out/report.txt"

report=$(cat "$tmp/out/report.tsv")
case "$report" in
  *"Total length"*) ;;
  *)
    echo "QUAST report.tsv missing Total length row: $report" >&2
    exit 1
    ;;
esac
case "$report" in
  *N50*1000* | *1000*N50*) ;;
  *)
    echo "Unexpected QUAST report.tsv content: $report" >&2
    exit 1
    ;;
esac
