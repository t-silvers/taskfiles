#!/usr/bin/env bash
# Run an isolated temporary-journal write, tag query, and JSON export smoke test with jrnl on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cfg="${tmp}/jrnl.yaml"
journal="${tmp}/smoke.txt"

cat >"$cfg" <<EOF
colors:
  body: none
  date: none
  tags: none
  title: none
default_hour: 9
default_minute: 0
editor: ""
encrypt: false
highlight: false
indent_character: "|"
journals:
  default: ${journal}
linewrap: 79
tagsymbols: "#@"
template: false
timeformat: "%Y-%m-%d %H:%M"
EOF

export XDG_CONFIG_HOME="${tmp}/config"

jrnl --config-file "$cfg" "2026-01-01 09:00: Smoke entry. Verifying @smoke tag."
test -s "$journal"

tags_out=$(jrnl --config-file "$cfg" --tags)
case "$tags_out" in
  *@smoke*) ;;
  *)
    printf 'expected @smoke in jrnl --tags output, got: %s\n' "$tags_out" >&2
    exit 1
    ;;
esac

json_out=$(jrnl --config-file "$cfg" -n 1 --format json)
case "$json_out" in
  *"Smoke entry"*) ;;
  *)
    printf 'expected Smoke entry in jrnl JSON export, got: %s\n' "$json_out" >&2
    exit 1
    ;;
esac
