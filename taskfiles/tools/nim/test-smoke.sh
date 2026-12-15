#!/usr/bin/env bash
# Compile and execute an isolated offline Nim smoke test program on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/hello.nim" <<'EOF'
echo 6 * 7
EOF

nim c --hints:off --nimcache:"$tmp/nimcache" --out:"$tmp/hello" "$tmp/hello.nim"
out=$("$tmp/hello")
test "$out" = 42
