#!/usr/bin/env bash
# Run an isolated offline ty type-checking and rule-explanation smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

: >"$tmp/ty.toml"

cat >"$tmp/valid.py" <<'EOF'
def add(a: int, b: int) -> int:
    return a + b


total: int = add(1, 2)
EOF

cat >"$tmp/invalid.py" <<'EOF'
x: int = "not an int"
EOF

ty check --project "$tmp" --no-progress "$tmp/valid.py" >/dev/null

if ty check --project "$tmp" --no-progress "$tmp/invalid.py" >/dev/null 2>&1; then
  echo "expected ty check to report invalid-assignment" >&2
  exit 1
fi

out=$(ty explain rule invalid-assignment)
case "$out" in
  *invalid-assignment*) ;;
  *)
    echo "unexpected ty explain rule invalid-assignment output" >&2
    exit 1
    ;;
esac
