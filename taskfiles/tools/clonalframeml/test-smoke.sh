#!/usr/bin/env bash
# Run functional ClonalFrameML recombination inference smoke test on PATH.
set -euo pipefail

command -v ClonalFrameML >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/test.nwk" <<'EOF'
((1:0.1,2:0.1):0.1,(3:0.1,4:0.1):0.1);
EOF

cat >"$tmp/test.fasta" <<'EOF'
>1
ACGTCCGTCCGTACGT
>2
ACGTACGTACGTACGT
>3
ACGTACGTACGTTCGT
>4
ACGTACGTACGTACGT
EOF

ClonalFrameML "$tmp/test.nwk" "$tmp/test.fasta" "$tmp/out" >/dev/null

for suffix in \
  em.txt \
  importation_status.txt \
  labelled_tree.newick \
  ML_sequence.fasta \
  position_cross_reference.txt; do
  if [ ! -s "$tmp/out.$suffix" ]; then
    echo "Expected non-empty ClonalFrameML output missing: out.$suffix" >&2
    exit 1
  fi
done
