#!/usr/bin/env bash
# Run an isolated offline rsync dry-run, directory-contents sync, and exclude smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p "$tmp/src/nested" "$tmp/dst"
printf 'hello rsync\n' >"$tmp/src/nested/keep.txt"
printf 'skip me\n' >"$tmp/src/ignore.tmp"

# Dry-run must preview changes without creating destination files.
preview=$(rsync -ani --exclude='*.tmp' -- "$tmp/src/" "$tmp/dst")
case "$preview" in
  *keep.txt*) ;;
  *)
    echo "expected dry-run preview to mention keep.txt" >&2
    exit 1
    ;;
esac
test ! -e "$tmp/dst/nested/keep.txt"

# Real sync with trailing slash copies directory contents directly into dst and honors --exclude.
rsync -a --exclude='*.tmp' -- "$tmp/src/" "$tmp/dst"
test -f "$tmp/dst/nested/keep.txt"
test ! -e "$tmp/dst/src"
test ! -e "$tmp/dst/ignore.tmp"
out=$(cat "$tmp/dst/nested/keep.txt")
test "$out" = "hello rsync"
