#!/usr/bin/env bash
# Run an offline SRST2 gene-typing smoke test on synthetic single-end FASTQ reads.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Run with relative filenames inside $tmp to avoid unpatched v0.2.0 dot-in-path bugs.
cd -- "$tmp"

seq="ATGGCTAGCCTGAACGTTCCGGAATTCCATGCTAGTCAGTCATGCAAGGTTCCGAATCGGATCCGTAACGTTGCATGCTAGCGAATTCCGTACGTTAGGCTACGTAACGTTAGCGATGCA"
qual="IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII"

cat >testdb.fasta <<EOF
>1__testgene__testallele_1__1
$seq
EOF

: >sample1.fastq
i=1
while [ "$i" -le 20 ]; do
  printf '@read_%d\n%s\n+\n%s\n' "$i" "$seq" "$qual" >>sample1.fastq
  i=$((i + 1))
done

srst2 --input_se sample1.fastq --output smoke --gene_db testdb.fasta

report="smoke__genes__testdb__results.txt"
test -s "$report"
out=$(cat -- "$report")
case "$out" in
  *sample1*testallele_1*) ;;
  *)
    echo "Unexpected SRST2 smoke report:" >&2
    printf '%s\n' "$out" >&2
    exit 1
    ;;
esac
