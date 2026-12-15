#!/usr/bin/env bash
# Run offline ShellCheck pass and SC2086 detection smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/clean.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "ok"
EOF

cat >"$tmp/unquoted.sh" <<'EOF'
#!/usr/bin/env bash
echo $1
EOF

shellcheck --norc "$tmp/clean.sh"

set +e
warn_out=$(shellcheck --norc -f gcc "$tmp/unquoted.sh" 2>&1)
rc=$?
set -e

test "$rc" -ne 0
case "$warn_out" in
  *SC2086*) ;;
  *)
    echo "expected SC2086 diagnostic, got: $warn_out" >&2
    exit 1
    ;;
esac
