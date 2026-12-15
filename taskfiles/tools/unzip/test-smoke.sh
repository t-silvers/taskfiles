#!/usr/bin/env bash
# Run offline Info-ZIP unzip integrity-check, list, stdout-cat, and extract smoke tests on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/src/sub" "$tmp/out" "$tmp/flat"
printf 'hello unzip\n' >"$tmp/src/sub/hello.txt"

archive="$tmp/sample.zip"
if command -v zip >/dev/null 2>&1; then
  (cd -- "$tmp/src" && zip -q "$archive" sub/hello.txt)
elif command -v python >/dev/null 2>&1; then
  python -c 'import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as zf:
    zf.write(sys.argv[2], "sub/hello.txt")' "$archive" "$tmp/src/sub/hello.txt"
else
  echo "zip or python is required to create the smoke-test archive" >&2
  exit 1
fi

test -s "$archive"

unzip -tq "$archive" >/dev/null

listing=$(unzip -l "$archive")
case "$listing" in
  *sub/hello.txt*) ;;
  *)
    echo "Unexpected unzip -l listing: $listing" >&2
    exit 1
    ;;
esac

names=$(unzip -Z -1 "$archive")
test "$names" = "sub/hello.txt"

content=$(unzip -p "$archive" sub/hello.txt)
test "$content" = "hello unzip"

unzip -qq -n "$archive" -d "$tmp/out"
test "$(cat -- "$tmp/out/sub/hello.txt")" = "hello unzip"

unzip -qq -n -j "$archive" -d "$tmp/flat"
test "$(cat -- "$tmp/flat/hello.txt")" = "hello unzip"
