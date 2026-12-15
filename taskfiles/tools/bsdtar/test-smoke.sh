#!/usr/bin/env bash
# Run functional bsdtar create, list, extract, and stdout-cat smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/src" "$tmp/out"
printf 'hello bsdtar\n' >"$tmp/src/hello.txt"

bsdtar -c -a -C "$tmp/src" -f "$tmp/sample.tar.gz" -- hello.txt
test -s "$tmp/sample.tar.gz"

listing=$(bsdtar -t -f "$tmp/sample.tar.gz")
case "$listing" in
  *hello.txt*) ;;
  *)
    echo "Unexpected bsdtar listing: $listing" >&2
    exit 1
    ;;
esac

bsdtar -x -C "$tmp/out" -f "$tmp/sample.tar.gz"
test "$(cat -- "$tmp/out/hello.txt")" = "hello bsdtar"
test "$(bsdtar -xO -f "$tmp/sample.tar.gz" -- hello.txt)" = "hello bsdtar"
