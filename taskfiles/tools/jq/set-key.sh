#!/usr/bin/env bash
# Atomically set a literal top-level string KEY to VALUE in a regular JSON object FILE.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  printf 'usage: %s <file> <key> <value>\n' "$0" >&2
  exit 2
fi

file=$1
key=$2
value=$3

if [ -L "$file" ] || [ ! -f "$file" ]; then
  printf 'FILE must be a regular file, not a symlink or directory: %s\n' "$file" >&2
  exit 1
fi

dir=$(dirname -- "$file")
tmp=$(mktemp -- "${dir%/}/.jq-set.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT

mode=$(stat -c '%a' -- "$file" 2>/dev/null || stat -f '%OLp' -- "$file")
jq --arg key "$key" --arg val "$value" \
  'if type == "object" then .[$key] = $val else ("expected top-level JSON object\n" | halt_error(1)) end' \
  -- "$file" >"$tmp"
chmod -- "$mode" "$tmp"
mv -- "$tmp" "$file"
