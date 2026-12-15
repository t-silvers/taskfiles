#!/usr/bin/env bash
# Verify quartet_dist and triplet_dist on PATH against small Newick trees with known distances.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

first="$tmp/first.tree"
second="$tmp/second.tree"

check_tool() {
  local tool=$1
  local tree1=$2
  local tree2=$3
  local got

  printf '%s\n' "$tree1" >"$first"
  printf '%s\n' "$tree2" >"$second"

  got=$("$tool" "$first" "$first" | tr -d '[:space:]')
  if [ "$got" != "0" ]; then
    printf '%s: expected 0 for identical trees, got %s\n' "$tool" "$got" >&2
    exit 1
  fi

  got=$("$tool" "$first" "$second" | tr -d '[:space:]')
  if [ "$got" != "1" ]; then
    printf '%s: expected 1 for differing topologies, got %s\n' "$tool" "$got" >&2
    exit 1
  fi

  printf '%s: identical=0, different=1\n' "$tool"
}

check_tool quartet_dist '((a,b),(c,d));' '((a,c),(b,d));'
check_tool triplet_dist '((a,b),c);' '((a,c),b);'
