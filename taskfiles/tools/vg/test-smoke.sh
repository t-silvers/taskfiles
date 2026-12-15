#!/usr/bin/env bash
# Run offline variation graph construct, stats, and GFA view smoke test via PATH vg.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/ref.fa" <<'EOF'
>chr1
ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT
EOF

vg construct -r "$tmp/ref.fa" >"$tmp/graph.vg"
test -s "$tmp/graph.vg"

stats=$(vg stats -z "$tmp/graph.vg")
case "$stats" in
  *nodes*) ;;
  *)
    echo "Unexpected vg stats output: $stats" >&2
    exit 1
    ;;
esac

if ! vg view "$tmp/graph.vg" | awk -F'\t' '$1 == "S" { found = 1 } END { exit !found }'; then
  echo "Unexpected vg view GFA output" >&2
  exit 1
fi
