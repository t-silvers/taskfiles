#!/usr/bin/env bash
# Run functional Gubbins C backend SNP extraction smoke test on PATH.
set -euo pipefail

command -v gubbins >/dev/null
command -v run_gubbins.py >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/test.aln" <<'EOF'
>seq1
ACGTACGTACGTACGTACGT
>seq2
ACGTACGTCCGTACGTACGT
>seq3
ACGTACGTACGTACGTTCGT
>seq4
ACGTACGTACGTACGTACGT
EOF

(
  cd -- "$tmp"
  gubbins "$tmp/test.aln" >/dev/null
)

for suffix in vcf snp_sites.aln phylip; do
  if [ ! -s "$tmp/test.aln.$suffix" ]; then
    echo "Expected non-empty Gubbins SNP output missing: test.aln.$suffix" >&2
    exit 1
  fi
done

grep -Fq '#CHROM' "$tmp/test.aln.vcf"
grep -Fq '>seq1' "$tmp/test.aln.snp_sites.aln"
