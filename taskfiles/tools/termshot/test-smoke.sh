#!/usr/bin/env bash
# Offline termshot PNG render smoke test using --raw-read (headless-safe, no PTY needed).
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf '\033[1;32mtermshot\033[0m smoke ok\n' >"$tmp/input.txt"

termshot --raw-read "$tmp/input.txt" --filename "$tmp/out.png"
test -s "$tmp/out.png"

magic=$(od -An -tx1 -N 4 "$tmp/out.png" | tr -d ' \t\n')
if [ "$magic" != "89504e47" ]; then
  echo "Expected PNG magic 89504e47, got: $magic" >&2
  exit 1
fi
