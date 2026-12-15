#!/usr/bin/env bash
# Run a self-contained temporary Bats suite against PATH bats.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat <<'EOF' >"$tmp/smoke.bats"
@test "bats smoke assertion" {
  [ 1 -eq 1 ]
}
EOF

out=$(bats --tap "$tmp/smoke.bats")
case "$out" in
  *"ok 1 bats smoke assertion"*) ;;
  *) exit 1 ;;
esac
