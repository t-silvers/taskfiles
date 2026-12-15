#!/usr/bin/env bash
# Run an isolated offline yadm init, add, list, and introspect smoke test in a temp directory.
set -euo pipefail

tmpdir=$(mktemp -d)
trap 'rm -rf -- "$tmpdir"' EXIT

work_dir="$tmpdir/home"
yadm_dir="$tmpdir/config"
yadm_data="$tmpdir/data"
mkdir -p -- "$work_dir" "$yadm_dir" "$yadm_data"

cmds=$(yadm introspect commands)
case "$cmds" in
  *clone* | *init*) ;;
  *)
    printf 'unexpected yadm introspect commands output\n' >&2
    exit 1
    ;;
esac

HOME="$work_dir" yadm --yadm-dir "$yadm_dir" --yadm-data "$yadm_data" init -w "$work_dir" >/dev/null
printf 'hello=world\n' >"$work_dir/.example-dotfile"
HOME="$work_dir" yadm --yadm-dir "$yadm_dir" --yadm-data "$yadm_data" add "$work_dir/.example-dotfile"
tracked=$(HOME="$work_dir" yadm --yadm-dir "$yadm_dir" --yadm-data "$yadm_data" list -a)
case "$tracked" in
  *.example-dotfile*) ;;
  *)
    printf 'expected .example-dotfile in yadm list -a output, got: %s\n' "$tracked" >&2
    exit 1
    ;;
esac
