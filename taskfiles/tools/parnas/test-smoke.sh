#!/usr/bin/env bash
# Offline PARNAS smoke test exercising k-medoids representative selection, clustering, and subtree pruning.
set -euo pipefail

command -v parnas >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/tree.nwk" <<'EOF'
(((A1:0.01,A2:0.01):0.02,A3:0.01):0.50,((B1:0.01,B2:0.01):0.02,B3:0.01):0.50);
EOF

out=$(parnas -t "$tmp/tree.nwk" -n 2 --clusters "$tmp/clusters.tsv" --subtree "$tmp/subtree.nex")

case "$out" in
  *A[123]*B[123]* | *B[123]*A[123]*) ;;
  *)
    echo "Expected one representative from each clade (A* and B*), got:" >&2
    echo "$out" >&2
    exit 1
    ;;
esac

if [ ! -s "$tmp/clusters.tsv" ]; then
  echo "Expected non-empty cluster partition file at $tmp/clusters.tsv" >&2
  exit 1
fi

line_count=$(wc -l <"$tmp/clusters.tsv" | tr -d '[:space:]')
if [ "$line_count" -ne 6 ]; then
  echo "Expected 6 clustered taxa in $tmp/clusters.tsv, got $line_count" >&2
  exit 1
fi

if [ ! -s "$tmp/subtree.nex" ] || ! grep -qi "NEXUS" "$tmp/subtree.nex"; then
  echo "Expected valid NEXUS subtree at $tmp/subtree.nex" >&2
  exit 1
fi
