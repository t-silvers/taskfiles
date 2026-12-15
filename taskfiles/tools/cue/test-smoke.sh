#!/usr/bin/env bash
# Offline smoke test for cue fmt, vet, eval, and export on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat <<'EOF' >"$tmp/schema.cue"
#Item: {
name: string
count: int & >0
}
EOF

printf '{"name": "widget", "count": 3}\n' >"$tmp/data.json"

cue fmt "$tmp/schema.cue"
cue fmt --check "$tmp/schema.cue"
cue vet -c -d '#Item' "$tmp/schema.cue" "$tmp/data.json"

eval_out=$(cue eval -c -d '#Item' "$tmp/schema.cue" "$tmp/data.json")
case "$eval_out" in
  *'name: "widget"'*) ;;
  *)
    echo "Unexpected cue eval output: $eval_out" >&2
    exit 1
    ;;
esac

export_out=$(cue export -d '#Item' --out yaml "$tmp/schema.cue" "$tmp/data.json")
case "$export_out" in
  *"name: widget"*) ;;
  *)
    echo "Unexpected cue export output (missing name): $export_out" >&2
    exit 1
    ;;
esac
case "$export_out" in
  *"count: 3"*) ;;
  *)
    echo "Unexpected cue export output (missing count): $export_out" >&2
    exit 1
    ;;
esac
