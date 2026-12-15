#!/usr/bin/env bash
# Run offline stdin, output-file, and inline JSON repair smoke tests with json_repair on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

stdin_out=$(printf "{name: 'ada', items: [1, 2,],}\n" | json_repair)
case "$stdin_out" in
  *'"name": "ada"'*) ;;
  *)
    printf 'unexpected stdin repair output: %s\n' "$stdin_out" >&2
    exit 1
    ;;
esac
case "$stdin_out" in
  *",]"* | *",}"*)
    printf 'trailing comma remained in stdin repair output: %s\n' "$stdin_out" >&2
    exit 1
    ;;
esac

broken="${tmp}/broken.json"
fixed="${tmp}/fixed.json"
printf '{"ok": true, "count": 3,}\n' >"$broken"

json_repair -o "$fixed" "$broken"
test -s "$fixed"

inline_target="${tmp}/inline.json"
cp -- "$broken" "$inline_target"
json_repair --inline "$inline_target"
inline_out=$(cat "$inline_target")
case "$inline_out" in
  *'"count": 3'*) ;;
  *)
    printf 'unexpected inline repair output: %s\n' "$inline_out" >&2
    exit 1
    ;;
esac
case "$inline_out" in
  *",}"*)
    printf 'trailing comma remained in inline repair output: %s\n' "$inline_out" >&2
    exit 1
    ;;
esac
