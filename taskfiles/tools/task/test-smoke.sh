#!/usr/bin/env bash
# Isolated go-task smoke test: --init, --list-all --json, --summary, and default execution.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

task --init "$tmp" >/dev/null
test -f "$tmp/Taskfile.yml"

list_json=$(task -d "$tmp" --list-all --json)
case "$list_json" in
  *'"name": "default"'* | *'"name":"default"'*) ;;
  *)
    echo "Unexpected --list-all --json output: $list_json" >&2
    exit 1
    ;;
esac

summary_out=$(task -d "$tmp" --summary default)
case "$summary_out" in
  *"task: default"*) ;;
  *)
    echo "Unexpected --summary output: $summary_out" >&2
    exit 1
    ;;
esac

run_out=$(task -d "$tmp" default)
case "$run_out" in
  *"Hello, world!"*) ;;
  *)
    echo "Unexpected task execution output: $run_out" >&2
    exit 1
    ;;
esac
