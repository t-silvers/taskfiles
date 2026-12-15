#!/usr/bin/env bash
# Offline PyScaffold smoke test exercising putup in an isolated temporary directory.
set -euo pipefail

command -v putup >/dev/null
command -v git >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/gitconfig" <<'EOF'
[user]
  name = Smoke Test
  email = smoke@example.com
[init]
  defaultBranch = main
EOF

GIT_CONFIG_GLOBAL="$tmp/gitconfig" \
  GIT_CONFIG_NOSYSTEM=1 \
  putup --no-skeleton --package smoke_pkg "$tmp/smoke-project"

for expected in \
  "$tmp/smoke-project/pyproject.toml" \
  "$tmp/smoke-project/setup.cfg" \
  "$tmp/smoke-project/src/smoke_pkg/__init__.py"; do
  if [ ! -f "$expected" ]; then
    echo "Expected generated PyScaffold file missing: $expected" >&2
    exit 1
  fi
done
