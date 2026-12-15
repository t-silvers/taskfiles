#!/usr/bin/env bash
# Print a deterministic sorted line-set comparison without modifying either input.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "Usage: compare-lines.sh OP FIRST SECOND" >&2
  exit 2
fi

op=$1
first=$2
second=$3

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

LC_ALL=C sort -u <"$first" >"$tmp/a"
LC_ALL=C sort -u <"$second" >"$tmp/b"

case "$op" in
  intersection) LC_ALL=C comm -12 -- "$tmp/a" "$tmp/b" ;;
  only-first) LC_ALL=C comm -23 -- "$tmp/a" "$tmp/b" ;;
  only-second) LC_ALL=C comm -13 -- "$tmp/a" "$tmp/b" ;;
  difference)
    LC_ALL=C comm -23 -- "$tmp/a" "$tmp/b" >"$tmp/d"
    LC_ALL=C comm -13 -- "$tmp/a" "$tmp/b" >>"$tmp/d"
    LC_ALL=C sort -- "$tmp/d"
    ;;
  *)
    echo "Unknown comparison operation: $op" >&2
    exit 2
    ;;
esac
