#!/usr/bin/env bash
# Run offline DNA alignment check and ML tree search smoke test with raxml-ng on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Synthetic 5-taxon 60 bp DNA alignment with informative sites and distinct taxa.
cat >"$tmp/align.fa" <<'EOF'
>TaxonA
ATGCTAGCTAGCTGATCGATCGATCGATCGTAGCTAGCTAGCTGATCGATCGATCGATCG
>TaxonB
ATGCTAGCTAGCTGATCGATCGATCGATCGTAGCTAGCGAGCTGATCGATCGATCGTTCG
>TaxonC
ACGCTAGCTAGCTGATCGATTGATCGAACGTAGCTAGCTAGCTGATCGATCGAACGATCG
>TaxonD
ACGCTAGCTAGCTGATCGATTGATCGAACGTAGCTAGCGAGCTGATCGATCGAACGTTCG
>TaxonE
ACGCTAGCGAGCTGATCGATTGTTCGAACGTAGCTAGCGAGCTGATCGATCGATCGAACG
EOF

raxml-ng \
  --check \
  --msa "$tmp/align.fa" \
  --model GTR+G \
  --prefix "$tmp/check"

raxml-ng \
  --search \
  --msa "$tmp/align.fa" \
  --model GTR+G \
  --tree 'pars{1}' \
  --threads 1 \
  --seed 12345 \
  --prefix "$tmp/smoke"

test -s "$tmp/smoke.raxml.bestTree"
test -s "$tmp/smoke.raxml.bestModel"
test -s "$tmp/smoke.raxml.log"
grep -q ');$' "$tmp/smoke.raxml.bestTree"
grep -q 'TaxonA' "$tmp/smoke.raxml.bestTree"
grep -q 'TaxonE' "$tmp/smoke.raxml.bestTree"
