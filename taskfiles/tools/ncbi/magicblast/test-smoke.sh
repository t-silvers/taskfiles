#!/usr/bin/env bash
# Run functional magicblast alignment smoke test against a synthetic FASTA subject on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ref='ATGCGTACCTGGAATCGGCTAGCAATTCGGATCCGTTACGAACTGGCTTAGCCTGAATCGGATACGTTCGACCTGGATCAATCGAGCTTACCGGAATCGGTAGCTTACGGAACTGGCT'
read_seq='AGCAATTCGGATCCGTTACGAACTGGCTTAGCCTGAATCGGATACGTTCGACCTGGATCAATCGAGCTTACCGGAATCGG'

printf '>ref1\n%s\n' "$ref" >"$tmp/ref.fa"
printf '>r1\n%s\n' "$read_seq" >"$tmp/reads.fa"

out=$(magicblast -query "$tmp/reads.fa" -subject "$tmp/ref.fa" -splice F -no_unaligned -outfmt tabular)

if ! grep -Eq '^r1[[:space:]]+ref1[[:space:]]+100' <<<"$out"; then
  echo "Unexpected magicblast smoke output: $out" >&2
  exit 1
fi
