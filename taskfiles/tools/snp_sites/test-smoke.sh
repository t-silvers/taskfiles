#!/usr/bin/env bash
# Run offline SNP-sites multi-FASTA, VCF, PHYLIP, and constant-site count smoke tests on PATH.
set -euo pipefail

command -v snp-sites >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/aln.fa" <<'EOF'
>seq1
ACGTACGTACGTACGTACGT
>seq2
ACGTACGTCCGTACGTACGT
>seq3
ACGTACGTACGTACGTTCGT
>seq4
ACGTACGTACGTACGTACGT
EOF

snp-sites -m -o "$tmp/snps.aln" "$tmp/aln.fa"
grep -Fq '>seq1' "$tmp/snps.aln"
grep -Fq 'CA' "$tmp/snps.aln"

snp-sites -v -o "$tmp/snps.vcf" "$tmp/aln.fa"
grep -Fq '#CHROM' "$tmp/snps.vcf"
grep -Fq $'\t9\t' "$tmp/snps.vcf"

snp-sites -p -o "$tmp/snps.phy" "$tmp/aln.fa"
grep -Fq '4 2' "$tmp/snps.phy"

const_out=$(snp-sites -C "$tmp/aln.fa")
case "$const_out" in
  [0-9]*,[0-9]*,[0-9]*,[0-9]*) ;;
  *)
    echo "Unexpected snp-sites -C output: $const_out" >&2
    exit 1
    ;;
esac
