#!/usr/bin/env bash
# Run functional FASTA2AGP scaffold-to-AGP smoke test using binary on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat <<'EOF' >"$tmp/scaffolds.fasta"
>scaf1
ACGTACGTACGTACGTACGTNNNNNNNNNNNNTGCATGCATGCATGCATGCA
EOF

FASTA2AGP -i "$tmp/scaffolds.fasta" -o "$tmp/contigs.fasta" -a "$tmp/contigs.agp" -n 10 -c 20

test -s "$tmp/contigs.fasta"
test -s "$tmp/contigs.agp"
grep -q '^>contig_001$' "$tmp/contigs.fasta"
grep -q '^>contig_002$' "$tmp/contigs.fasta"
awk -F'\t' '
  NR == 1 && $1 == "scaffold_001" && $2 == 1 && $3 == 20 && $5 == "W" && $6 == "contig_001" { ok1 = 1 }
  NR == 2 && $1 == "scaffold_001" && $2 == 21 && $3 == 32 && $5 == "N" && $6 == 12 && $7 == "scaffold" { ok2 = 1 }
  NR == 3 && $1 == "scaffold_001" && $2 == 33 && $3 == 52 && $5 == "W" && $6 == "contig_002" { ok3 = 1 }
  END { exit !(ok1 && ok2 && ok3) }
' "$tmp/contigs.agp"
