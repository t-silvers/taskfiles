#!/usr/bin/env bash
# Run functional protein (cd-hit) and nucleotide (cd-hit-est) clustering smoke tests on PATH.
set -euo pipefail

command -v cd-hit >/dev/null
command -v cd-hit-est >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/proteins.faa" <<'EOF'
>prot1
MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKVKALPDAQFEVVHSLAKWKRQ
>prot2
MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKVKALPDAQFEVVHSLAKWKRQ
>prot3
GSLVTVRGDKVILEHGLKPVEIDGKTYTFQADKTVTLTVNDVSYKGEVTLTGEKFHQWPIMNCYARSDLEQPKVWHTAN
EOF

cd-hit -i "$tmp/proteins.faa" -o "$tmp/prot_out.faa" -c 0.9 -n 5 -M 200 -T 1 >/dev/null
test -s "$tmp/prot_out.faa"
test -s "$tmp/prot_out.faa.clstr"
prot_clusters=$(grep -c '^>Cluster ' "$tmp/prot_out.faa.clstr")
[ "$prot_clusters" -eq 2 ]

cat >"$tmp/genes.fna" <<'EOF'
>seq1
ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCGATGCTAGCATCGATCGTAG
>seq2
ATGCTAGCTAGTCGATCGATGCTAGCATCGATCGTAGCTAGCATGCATGCTAGTCGATCGATGCTAGCATCGATCGTAG
>seq3
CGTACGTAGGCCTTAAGGTTCCAAACTGGAACCTTGGCCAATGGAACCGGTTACGTACCTGGCCAAGGCCTTGGAAACC
EOF

cd-hit-est -i "$tmp/genes.fna" -o "$tmp/gene_out.fna" -c 0.95 -n 10 -M 200 -T 1 >/dev/null
test -s "$tmp/gene_out.fna"
test -s "$tmp/gene_out.fna.clstr"
gene_clusters=$(grep -c '^>Cluster ' "$tmp/gene_out.fna.clstr")
[ "$gene_clusters" -eq 2 ]
