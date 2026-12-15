#!/usr/bin/env bash
# Run offline uv metadata and isolated venv creation smoke tests on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

uv self version >/dev/null
test -n "$(uv cache dir)"
test -n "$(uv python dir)"
test -n "$(uv tool dir)"

venv_dir="$tmp/venv"
uv venv --no-project --offline --no-python-downloads -- "$venv_dir" >/dev/null

venv_python="$venv_dir/bin/python"
test -x "$venv_python"

out=$("$venv_python" -c 'import sys; print(sys.prefix != sys.base_prefix)')
test "$out" = "True"
