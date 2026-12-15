#!/usr/bin/env bash
# Run offline yamllint pass, file-discovery, and diagnostic-failure smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/clean.yml" <<'EOF'
---
name: example
items:
  - alpha
  - beta
EOF

cat >"$tmp/bad.yml" <<'EOF'
---
name: example
name: duplicate
EOF

yamllint -s -d default "$tmp/clean.yml"

listed=$(yamllint --list-files -d default "$tmp")
case "$listed" in
  *clean.yml*) ;;
  *)
    echo "expected clean.yml in --list-files output, got: $listed" >&2
    exit 1
    ;;
esac

set +e
err_out=$(yamllint -s -d default -f parsable "$tmp/bad.yml" 2>&1)
rc=$?
set -e

test "$rc" -ne 0
case "$err_out" in
  *key-duplicates*) ;;
  *)
    echo "expected key-duplicates diagnostic, got: $err_out" >&2
    exit 1
    ;;
esac
