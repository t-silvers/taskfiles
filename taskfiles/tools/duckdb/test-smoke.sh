#!/usr/bin/env bash
# Run an in-memory SQL evaluation and Parquet roundtrip smoke test with duckdb on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

answer=$(duckdb -init /dev/null -csv -noheader -c "SELECT 2 * 3 * 7;")
test "$answer" = "42"

parquet_file="$tmp/smoke.parquet"
esc_path=${parquet_file//\'/\'\'}

duckdb -init /dev/null -c "COPY (SELECT 1 AS id, 'duck' AS name) TO '$esc_path' (FORMAT parquet);"
test -s "$parquet_file"

row=$(duckdb -init /dev/null -csv -noheader -c "SELECT id, name FROM read_parquet('$esc_path');")
test "$row" = "1,duck"
