#!/usr/bin/env bash
# Run functional GNU coreutils smoke test (version-sort, date -d, numfmt, sha256sum, realpath) on PATH.
set -euo pipefail

prefix=""
if out=$(ls --version 2>&1) && [[ $out == *"GNU coreutils"* ]]; then
  prefix=""
elif out=$(gls --version 2>&1) && [[ $out == *"GNU coreutils"* ]]; then
  prefix="g"
else
  echo "GNU coreutils not found on PATH (checked ls and gls)" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

sorted=$(printf 'v10\nv2\nv1\n' | "${prefix}sort" --version-sort)
test "$sorted" = "$(printf 'v1\nv2\nv10')"

epoch=$("${prefix}date" -u -d @0 +%Y-%m-%d)
test "$epoch" = "1970-01-01"

human=$("${prefix}numfmt" --to=iec 1048576)
test "$human" = "1.0M"

mkdir -p -- "$tmp/sub"
: >"$tmp/empty.txt"

digest=$("${prefix}sha256sum" -- "$tmp/empty.txt")
case "$digest" in
  e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855*) ;;
  *)
    echo "Unexpected sha256sum output: $digest" >&2
    exit 1
    ;;
esac

canon_tmp=$("${prefix}realpath" -- "$tmp")
resolved=$("${prefix}realpath" -- "$tmp/sub/../empty.txt")
test "$resolved" = "$canon_tmp/empty.txt"
