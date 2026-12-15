#!/usr/bin/env bash
# Run an isolated offline Ruff lint, autofix, and format smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample.py" <<'EOF'
import os
x=1+2
print(x)
EOF

if ruff check --isolated --no-cache "$tmp/sample.py" >/dev/null 2>&1; then
  echo "expected ruff check to flag unused import F401" >&2
  exit 1
fi

ruff check --isolated --no-cache --fix "$tmp/sample.py" >/dev/null
ruff format --isolated --no-cache "$tmp/sample.py" >/dev/null
ruff check --isolated --no-cache "$tmp/sample.py" >/dev/null
ruff format --isolated --no-cache --check "$tmp/sample.py" >/dev/null

out=$(ruff rule F401)
case "$out" in
  *unused-import*) ;;
  *)
    echo "unexpected ruff rule F401 output" >&2
    exit 1
    ;;
esac
