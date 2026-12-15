#!/usr/bin/env bash
# Run functional bowtie2-build, bowtie2-inspect, and bowtie2 alignment smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ref='ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCGATGCTAGCATCGATCGATCGTAGCTAGCTAGCATGCATGCTAGTCGATCGATGCTAGC'
read_seq='GTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCG'
qual='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

printf '>ref1\n%s\n' "$ref" >"$tmp/ref.fa"
printf '@r1\n%s\n+\n%s\n' "$read_seq" "$qual" >"$tmp/reads.fq"

bowtie2-build -q "$tmp/ref.fa" "$tmp/ref"
names=$(bowtie2-inspect -n "$tmp/ref")
case "$names" in
  *ref1*) ;;
  *)
    echo "Unexpected bowtie2-inspect output: $names" >&2
    exit 1
    ;;
esac

bowtie2 -x "$tmp/ref" -U "$tmp/reads.fq" -S "$tmp/aln.sam" 2>/dev/null
test -s "$tmp/aln.sam"
grep -qE '^r1[[:space:]]+0[[:space:]]+ref1[[:space:]]+11[[:space:]]+[0-9]+[[:space:]]+50M[[:space:]]' "$tmp/aln.sam"
