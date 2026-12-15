#!/usr/bin/env bash
set -euo pipefail

command -v bedtools >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

printf 'chr1\t20\t30\nchr1\t10\t25\n' >"$tmp/unsorted.bed"
printf 'chr1\t15\t22\n' >"$tmp/b.bed"

sorted=$(bedtools sort -i "$tmp/unsorted.bed")
expected_sorted=$(printf 'chr1\t10\t25\nchr1\t20\t30')
[ "$sorted" = "$expected_sorted" ]

merged=$(printf '%s\n' "$sorted" | bedtools merge -i stdin)
expected_merged=$(printf 'chr1\t10\t30')
[ "$merged" = "$expected_merged" ]

isec=$(printf '%s\n' "$merged" | bedtools intersect -a stdin -b "$tmp/b.bed")
expected_isec=$(printf 'chr1\t15\t22')
[ "$isec" = "$expected_isec" ]

sub=$(printf '%s\n' "$merged" | bedtools subtract -a stdin -b "$tmp/b.bed")
expected_sub=$(printf 'chr1\t10\t15\nchr1\t22\t30')
[ "$sub" = "$expected_sub" ]
