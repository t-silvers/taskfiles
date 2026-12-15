#!/usr/bin/env bash
# Run offline zizmor clean-workflow and template-injection detection smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p "$tmp/clean/.github/workflows" "$tmp/vuln/.github/workflows"

cat >"$tmp/clean/.github/workflows/ci.yml" <<'EOF'
name: ci
on:
  push:
permissions: {}
jobs:
  ok:
    runs-on: ubuntu-latest
    steps:
      - run: echo ok
EOF

cat >"$tmp/vuln/.github/workflows/vuln.yml" <<'EOF'
name: vuln
on:
  issues:
    types: [opened]
jobs:
  bad:
    runs-on: ubuntu-latest
    steps:
      - run: echo "${{ github.event.issue.title }}"
EOF

clean_out=$(zizmor -q --offline --no-config --format json "$tmp/clean/.github/workflows/ci.yml")
test "$clean_out" = "[]"

set +e
vuln_out=$(zizmor -q --offline --no-config --format json "$tmp/vuln/.github/workflows/vuln.yml")
rc=$?
set -e

test "$rc" -ne 0
case "$vuln_out" in
  *template-injection*) ;;
  *)
    echo "expected template-injection finding, got: $vuln_out" >&2
    exit 1
    ;;
esac
