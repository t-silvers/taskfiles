#!/usr/bin/env bash
# Offline smoke test for csvkit CLI tools on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

csv="$tmp/sample.csv"
printf 'name,team,score\nalice,a,10\nbob,b,20\ncarol,a,30\n' >"$csv"

cut_out=$(csvcut -c name,score "$csv")
case "$cut_out" in
  *"name,score"*"alice,10"*"carol,30"*) ;;
  *)
    echo "Unexpected csvcut output: $cut_out" >&2
    exit 1
    ;;
esac

grep_out=$(csvgrep -c team -m a "$csv")
case "$grep_out" in
  *"alice,a,10"*"carol,a,30"*) ;;
  *)
    echo "Unexpected csvgrep output: $grep_out" >&2
    exit 1
    ;;
esac
case "$grep_out" in
  *"bob,b,20"*)
    echo "csvgrep unexpectedly included non-matching row" >&2
    exit 1
    ;;
esac

look_out=$(csvlook "$csv")
case "$look_out" in
  *"| name"*"| alice"*) ;;
  *)
    echo "Unexpected csvlook output: $look_out" >&2
    exit 1
    ;;
esac

count_out=$(csvstat --count "$csv")
case "$count_out" in
  *3*) ;;
  *)
    echo "Unexpected csvstat --count output: $count_out" >&2
    exit 1
    ;;
esac

sql_out=$(csvsql --query "SELECT COUNT(*) AS n FROM sample WHERE team = 'a'" "$csv")
case "$sql_out" in
  *2*) ;;
  *)
    echo "Unexpected csvsql output: $sql_out" >&2
    exit 1
    ;;
esac
