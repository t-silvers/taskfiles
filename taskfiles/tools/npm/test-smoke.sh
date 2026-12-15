#!/usr/bin/env bash
# Run an isolated offline npm metadata and dry-run pack smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/package.json" <<'EOF'
{
  "name": "npm-smoke-test",
  "version": "1.0.0"
}
EOF

name=$(npm --prefix "$tmp" --cache "$tmp/cache" --offline --ignore-scripts --no-audit --no-fund --update-notifier=false --logs-dir="$tmp/logs" --logs-max=0 --timing=false pkg get name)
test "$name" = '"npm-smoke-test"'

pack_out=$(
  cd "$tmp"
  npm --cache "$tmp/cache" --offline --ignore-scripts --no-audit --no-fund --update-notifier=false --logs-dir="$tmp/logs" --logs-max=0 --timing=false pack --dry-run --json --silent
)
case "$pack_out" in
  *npm-smoke-test-1.0.0.tgz*) ;;
  *)
    printf 'unexpected npm pack --dry-run output: %s\n' "$pack_out" >&2
    exit 1
    ;;
esac
