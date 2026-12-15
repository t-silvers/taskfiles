#!/usr/bin/env bash
# Run offline ntCard k-mer cardinality smoke test on synthetic FASTA reads.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

seq='AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATA'
i=1
while [ "$i" -le 10 ]; do
  printf '>read_%s\n%s\n' "$i" "$seq"
  i=$((i + 1))
done >"$tmp/reads.fa"

ntcard -k 12 -t 1 -r 16 -c 10 -p "$tmp/smoke" "$tmp/reads.fa" 2>/dev/null

hist="$tmp/smoke_k12.hist"
test -s "$hist"
awk -F'\t' '
  $1 == "F1" && $2 == 290 { has_f1 = 1 }
  $1 == "F0" && $2 + 0 >= 0 { has_f0 = 1 }
  END { exit !(has_f1 && has_f0) }
' "$hist"
