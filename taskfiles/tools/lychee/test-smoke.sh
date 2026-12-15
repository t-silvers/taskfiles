#!/usr/bin/env bash
# Run an offline local-link check and dump smoke test with lychee on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/target.md" <<'EOF'
# Target
EOF

cat >"$tmp/valid.md" <<'EOF'
See [target](./target.md) and [example](https://example.com).
EOF

cat >"$tmp/broken.md" <<'EOF'
See [missing](./does-not-exist.md).
EOF

cd -- "$tmp"

dumped=$(lychee --dump --no-ignore --no-progress ./valid.md)
case "$dumped" in
  *"https://example.com"*) ;;
  *)
    echo "Expected https://example.com in lychee --dump output" >&2
    exit 1
    ;;
esac

lychee --offline --no-ignore --no-progress ./valid.md >/dev/null

rc=0
lychee --offline --no-ignore --no-progress ./broken.md >/dev/null 2>&1 || rc=$?
if [ "$rc" -ne 2 ]; then
  echo "Expected exit status 2 for broken local link, got $rc" >&2
  exit 1
fi
