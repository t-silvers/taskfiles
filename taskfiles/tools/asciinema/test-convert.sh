#!/usr/bin/env bash
# Verify asciinema v3 offline cast-to-text conversion on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf '{"version": 2, "width": 80, "height": 24}\n[0.1, "o", "hello asciinema\\r\\n"]\n' >"$tmp/sample.cast"
asciinema convert "$tmp/sample.cast" "$tmp/sample.txt"
test -s "$tmp/sample.txt"
out=$(cat "$tmp/sample.txt")
case "$out" in *'hello asciinema'*) ;; *) exit 1 ;; esac
