#!/usr/bin/env bash
# Offline round-trip smoke test for d4tools: create from .bedgraph, view, stat, and index build.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf 'chr1\t20\n' >"$tmp/genome.txt"
printf 'chr1\t0\t10\t5\nchr1\t10\t20\t15\n' >"$tmp/input.bedgraph"

d4tools create -z -g "$tmp/genome.txt" "$tmp/input.bedgraph" "$tmp/out.d4"

view_out=$(d4tools view "$tmp/out.d4")
case "$view_out" in
  *"chr1"*"5"*"15"*) ;;
  *)
    echo "Unexpected d4tools view output: $view_out" >&2
    exit 1
    ;;
esac

stat_out=$(d4tools stat "$tmp/out.d4")
case "$stat_out" in
  *"chr1"*"10"*) ;;
  *)
    echo "Unexpected d4tools stat output: $stat_out" >&2
    exit 1
    ;;
esac

d4tools index build --sum "$tmp/out.d4"
