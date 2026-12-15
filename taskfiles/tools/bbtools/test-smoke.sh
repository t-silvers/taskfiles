#!/usr/bin/env bash
# Run JVM-backed FASTA smoke tests against PATH BBTools scripts.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf '>s1\nACGTACGTACGTACGT\n>s2\nGGGGCCCCAAAATTTT\n' >"$tmp/in.fa"

reformat.sh in="$tmp/in.fa" out="$tmp/out.fa" ow=t
test -s "$tmp/out.fa"
grep -q 'ACGTACGTACGTACGT' "$tmp/out.fa"

bbduk.sh in="$tmp/in.fa" out="$tmp/clean.fa" minlength=10 ow=t
test -s "$tmp/clean.fa"
grep -q 'GGGGCCCCAAAATTTT' "$tmp/clean.fa"

stats_out=$(stats.sh in="$tmp/in.fa")
test -n "$stats_out"
