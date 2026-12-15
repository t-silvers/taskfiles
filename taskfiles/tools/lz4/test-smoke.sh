#!/usr/bin/env bash
# Run compress, integrity test, and decompress roundtrip smoke test with lz4 on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample.txt" <<'EOF'
The quick brown fox jumps over the lazy dog.
LZ4 lossless compression roundtrip verification line 1.
LZ4 lossless compression roundtrip verification line 2.
EOF

lz4 -z -k --content-size -- "$tmp/sample.txt" "$tmp/sample.txt.lz4"
test -s "$tmp/sample.txt.lz4"

lz4 -t -- "$tmp/sample.txt.lz4"

lz4 -d -k -- "$tmp/sample.txt.lz4" "$tmp/roundtrip.txt"
cmp -s "$tmp/sample.txt" "$tmp/roundtrip.txt"

lz4 -dc -- "$tmp/sample.txt.lz4" >"$tmp/stdout.txt"
cmp -s "$tmp/sample.txt" "$tmp/stdout.txt"
