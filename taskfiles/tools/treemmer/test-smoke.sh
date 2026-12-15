#!/usr/bin/env bash
# Run an isolated offline Treemmer leaf-listing and pruning smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

tree="$tmp/sample.nwk"
printf '(((A:0.01,B:0.02):0.10,(C:0.05,D:0.06):0.12):0.20,(E:0.30,F:0.35):0.15);\n' >"$tree"

treemmer "$tree" -sa -v 0 >/dev/null
all_list="${tree}_leaf_names_all"
if [ ! -s "$all_list" ]; then
  echo "expected Treemmer leaf list at $all_list" >&2
  exit 1
fi

all_count=$(awk 'NF {n++} END {print n + 0}' "$all_list")
if [ "$all_count" -ne 6 ]; then
  echo "expected 6 leaves in $all_list, got $all_count" >&2
  exit 1
fi

treemmer "$tree" -X 3 -np -v 0 >/dev/null
trimmed_tree="${tree}_trimmed_tree_X_3"
trimmed_list="${tree}_trimmed_list_X_3"

if [ ! -s "$trimmed_tree" ] || [ ! -s "$trimmed_list" ]; then
  echo "expected trimmed outputs at $trimmed_tree and $trimmed_list" >&2
  exit 1
fi

kept_count=$(awk 'NF {n++} END {print n + 0}' "$trimmed_list")
if [ "$kept_count" -ne 3 ]; then
  echo "expected 3 kept leaves in $trimmed_list, got $kept_count" >&2
  exit 1
fi
