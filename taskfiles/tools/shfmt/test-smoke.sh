#!/usr/bin/env bash
# Run offline shfmt format and diff-check smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/messy.sh" <<'EOF'
#!/usr/bin/env bash
case "$1" in
a)
echo ok
;;
esac
EOF

set +e
shfmt -d -i 2 -ci "$tmp/messy.sh" >/dev/null
rc=$?
set -e
test "$rc" -ne 0

shfmt -w -i 2 -ci "$tmp/messy.sh"
shfmt -d -i 2 -ci "$tmp/messy.sh" >/dev/null

cat >"$tmp/expected.sh" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  a)
    echo ok
    ;;
esac
EOF
cmp -s -- "$tmp/messy.sh" "$tmp/expected.sh"
