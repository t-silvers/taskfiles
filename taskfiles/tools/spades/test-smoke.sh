#!/usr/bin/env bash
# Run SPAdes built-in toy dataset assembly smoke test inside a temporary directory.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cd -- "$tmp"

args=(--test)
if [ -n "${THREADS:-}" ]; then
  args+=(-t "$THREADS")
fi

spades.py "${args[@]}"
test -s "$tmp/spades_test/contigs.fasta"
