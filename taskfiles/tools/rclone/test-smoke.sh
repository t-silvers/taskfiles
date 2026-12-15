#!/usr/bin/env bash
# Run offline local-to-local rclone copy, copyto, lsf, lsd, check, and sync smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p "$tmp/src/sub" "$tmp/dst"
printf 'alpha\n' >"$tmp/src/a.txt"
printf 'beta\n' >"$tmp/src/sub/b.txt"

# Use /dev/null config so the smoke test stays fully isolated from host remotes.
rclone --config /dev/null copy -- "$tmp/src" "$tmp/dst"
test -f "$tmp/dst/a.txt"
test -f "$tmp/dst/sub/b.txt"

rclone --config /dev/null copyto -- "$tmp/src/a.txt" "$tmp/single-renamed.txt"
test -f "$tmp/single-renamed.txt"
cmp -s "$tmp/src/a.txt" "$tmp/single-renamed.txt"

dirs=$(rclone --config /dev/null lsd -- "$tmp/dst")
case "$dirs" in
  *sub*) ;;
  *)
    echo "expected 'sub' directory in rclone lsd output" >&2
    exit 1
    ;;
esac

files=$(rclone --config /dev/null lsf --recursive --files-only -- "$tmp/dst")
case "$files" in
  *a.txt*sub/b.txt* | *sub/b.txt*a.txt*) ;;
  *)
    echo "expected a.txt and sub/b.txt in rclone lsf output" >&2
    exit 1
    ;;
esac

rclone --config /dev/null check -- "$tmp/src" "$tmp/dst"

# Verify dry-run sync leaves extraneous destination file untouched, then real sync removes it.
printf 'extra\n' >"$tmp/dst/stale.txt"
rclone --config /dev/null sync --dry-run -- "$tmp/src" "$tmp/dst"
test -f "$tmp/dst/stale.txt"

rclone --config /dev/null sync -- "$tmp/src" "$tmp/dst"
test ! -e "$tmp/dst/stale.txt"
rclone --config /dev/null check -- "$tmp/src" "$tmp/dst"
