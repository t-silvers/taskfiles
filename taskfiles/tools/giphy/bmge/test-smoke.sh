#!/usr/bin/env bash
# Run functional BMGE v2 nucleotide MSA trimming smoke test using binary on PATH.
set -euo pipefail

exe=${1:-BMGE}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat <<'EOF' >"$tmp/msa.fna"
>s1
ACGTACGTACGTACGT----GCTAGCTAGCTA
>s2
ACGTACGTACGTACGT----GCTAGCTAGCTA
>s3
ACGTACGTACGTACGT----GCTAGCTAGCTA
>s4
ACGTACGTACGTACGTACGTGCTAGCTAGCTA
EOF

"$exe" -i "$tmp/msa.fna" -t NT -o "$tmp/trimmed.fna"

test -s "$tmp/trimmed.fna"
grep -q '^>s1$' "$tmp/trimmed.fna"
grep -q 'ACGTACGTACGTACGT' "$tmp/trimmed.fna"
! grep -q -- '-' "$tmp/trimmed.fna"
