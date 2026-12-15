#!/usr/bin/env bash
# Run end-to-end faidx, view, quickcheck, sort, index, flagstat, stats, and depth smoke test via PATH samtools.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

{
  printf '>chr1\n'
  printf 'ACGTACGTACGTACGTACGT\n'
} >"$tmp/ref.fa"

samtools faidx "$tmp/ref.fa"
test -s "$tmp/ref.fa.fai"
subseq=$(samtools faidx "$tmp/ref.fa" chr1:5-12)
case "$subseq" in
  *ACGTACGT*) ;;
  *) exit 1 ;;
esac

{
  printf '@HD\tVN:1.6\tSO:unsorted\n'
  printf '@SQ\tSN:chr1\tLN:20\n'
  printf 'r1\t0\tchr1\t5\t60\t8M\t*\t0\t0\tACGTACGT\tIIIIIIII\n'
  printf 'r2\t0\tchr1\t1\t60\t8M\t*\t0\t0\tACGTACGT\tIIIIIIII\n'
} >"$tmp/in.sam"

samtools view -b -o "$tmp/unsorted.bam" "$tmp/in.sam"
samtools quickcheck "$tmp/unsorted.bam"

samtools sort -o "$tmp/sorted.bam" "$tmp/unsorted.bam"
samtools index "$tmp/sorted.bam"
test -s "$tmp/sorted.bam.bai"

flagstat=$(samtools flagstat "$tmp/sorted.bam")
case "$flagstat" in
  *"2 + 0 in total"*"2 + 0 mapped"*) ;;
  *) exit 1 ;;
esac

tab=$(printf '\t')
stats=$(samtools stats "$tmp/sorted.bam")
case "$stats" in
  *"SN${tab}sequences:${tab}2"*) ;;
  *) exit 1 ;;
esac

depth_pos5=$(samtools depth -r chr1:5-5 "$tmp/sorted.bam")
expected_depth=$(printf 'chr1\t5\t2')
test "$depth_pos5" = "$expected_depth"
