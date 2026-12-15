#!/usr/bin/env bash
# Print processes matching PIDs from pgrep (excluding self-matching PATTERN= wrapper lines),
# tolerating short-lived PIDs that exited between pgrep and ps while propagating real ps errors.
set -euo pipefail

if [ "$#" -ne 4 ]; then
  echo "Usage: status-match.sh PS_COLS PIDS_CSV FAIL_ON_MATCH EMPTY_MSG" >&2
  exit 2
fi

ps_cols=$1
pids_csv=$2
fail_on_match=$3
empty_msg=$4

if [ -n "$pids_csv" ]; then
  err_file=$(mktemp)
  trap 'rm -f -- "$err_file"' EXIT
  if out=$(ps -o "$ps_cols" -p "$pids_csv" 2>"$err_file"); then
    :
  else
    rc=$?
    if [ -s "$err_file" ] || [ "$rc" -gt 1 ]; then
      cat "$err_file" >&2
      exit "$rc"
    fi
    out=""
  fi
  if [ -n "$out" ]; then
    filtered=$(printf '%s\n' "$out" | awk 'NR==1 || $0 !~ /PATTERN=/')
    if [ "$(printf '%s\n' "$filtered" | wc -l)" -gt 1 ]; then
      printf '%s\n' "$filtered"
      if [ "$fail_on_match" = "true" ]; then
        exit 1
      fi
      exit 0
    fi
  fi
fi

if [ -n "$empty_msg" ]; then
  printf '%s\n' "$empty_msg"
fi
