#!/usr/bin/env bash
# Run functional bwa-mem2 index and bwa-mem2 mem alignment smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ref='ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCGATGCTAGCATCGATCGATCGTAGCTAGCTAGCATGCATGCTAGTCGATCGATGCTAGC'
read_seq='GTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCG'
qual='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

printf '>ref1\n%s\n' "$ref" >"$tmp/ref.fa"
printf '@r1\n%s\n+\n%s\n' "$read_seq" "$qual" >"$tmp/reads.fq"

bwa-mem2 index "$tmp/ref.fa" 2>/dev/null
test -s "$tmp/ref.fa.bwt.2bit.64"

bwa-mem2 mem "$tmp/ref.fa" "$tmp/reads.fq" >"$tmp/aln.sam" 2>/dev/null
test -s "$tmp/aln.sam"
grep -qE '^r1[[:space:]]+0[[:space:]]+ref1[[:space:]]+11[[:space:]]+[0-9]+[[:space:]]+50M[[:space:]]' "$tmp/aln.sam"
