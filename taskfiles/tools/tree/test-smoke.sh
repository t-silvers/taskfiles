#!/usr/bin/env bash
# Offline tree smoke test exercising listing, dirs-only, pruned pattern matching, and JSON output.
set -euo pipefail

command -v tree >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/alpha/beta" "$tmp/empty"
: >"$tmp/alpha/beta/keep.txt"
: >"$tmp/alpha/skip.log"

dirs_out=$(tree -d --noreport -- "$tmp")
case "$dirs_out" in
  *alpha*beta*empty*) ;;
  *)
    echo "Unexpected tree -d output" >&2
    exit 1
    ;;
esac

match_out=$(tree --prune -P '*.txt' --noreport -- "$tmp")
case "$match_out" in
  *keep.txt*) ;;
  *)
    echo "Expected keep.txt in pruned tree match output" >&2
    exit 1
    ;;
esac
case "$match_out" in
  *empty* | *skip.log*)
    echo "Expected empty directory and non-matching files to be pruned" >&2
    exit 1
    ;;
esac

json_out=$(tree -J -- "$tmp")
case "$json_out" in
  *'"type":"directory"'*'"keep.txt"'*) ;;
  *)
    echo "Unexpected tree -J JSON output" >&2
    exit 1
    ;;
esac
