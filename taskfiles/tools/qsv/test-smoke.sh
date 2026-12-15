#!/usr/bin/env bash
# Offline smoke test for qsv CLI subcommands on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

csv="$tmp/sample.csv"
printf 'name,team,score\nalice,a,10\nbob,b,20\ncarol,a,30\n' >"$csv"

headers_out=$(qsv headers --just-names "$csv")
case "$headers_out" in
  *name*team*score*) ;;
  *)
    echo "Unexpected qsv headers output: $headers_out" >&2
    exit 1
    ;;
esac

count_out=$(qsv count "$csv")
if [ "$count_out" != "3" ]; then
  echo "Unexpected qsv count output: $count_out" >&2
  exit 1
fi

stats_out=$(qsv stats "$csv")
case "$stats_out" in
  *field,type*score,Integer*) ;;
  *)
    echo "Unexpected qsv stats output: $stats_out" >&2
    exit 1
    ;;
esac

select_out=$(qsv select -- name,score "$csv")
case "$select_out" in
  *"name,score"*"alice,10"*"carol,30"*) ;;
  *)
    echo "Unexpected qsv select output: $select_out" >&2
    exit 1
    ;;
esac

search_out=$(qsv search --select team '^a$' "$csv")
case "$search_out" in
  *"alice,a,10"*"carol,a,30"*) ;;
  *)
    echo "Unexpected qsv search output: $search_out" >&2
    exit 1
    ;;
esac
case "$search_out" in
  *"bob,b,20"*)
    echo "qsv search unexpectedly included non-matching row" >&2
    exit 1
    ;;
esac

slice_out=$(qsv slice --start 1 --len 1 "$csv")
case "$slice_out" in
  *"name,team,score"*"bob,b,20"*) ;;
  *)
    echo "Unexpected qsv slice output: $slice_out" >&2
    exit 1
    ;;
esac

table_out=$(qsv table "$csv")
case "$table_out" in
  *name*team*score*alice*carol*) ;;
  *)
    echo "Unexpected qsv table output: $table_out" >&2
    exit 1
    ;;
esac
