#!/usr/bin/env bash
# Run MEGAHIT built-in --test assembly smoke test in an isolated temp directory.
set -euo pipefail

threads=${THREADS:-1}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

megahit --test -t "$threads" -o "$tmp/megahit_out" >/dev/null 2>&1

test -s "$tmp/megahit_out/final.contigs.fa"
grep -q '^>' "$tmp/megahit_out/final.contigs.fa"
