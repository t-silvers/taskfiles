#!/usr/bin/env bash
# Run offline non-interactive directory scan and JSON export smoke test with ncdu on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/data/sub"
printf 'hello ncdu smoke test\n' >"$tmp/data/sub/sample.txt"

ncdu -0 -o "$tmp/scan.json" -- "$tmp/data"
test -s "$tmp/scan.json"

out=$(cat -- "$tmp/scan.json")
case "$out" in
  *sample.txt*) ;;
  *)
    echo "Expected sample.txt in ncdu JSON export" >&2
    exit 1
    ;;
esac
