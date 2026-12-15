#!/usr/bin/env bash
# Run non-secret Expect interactive dialogue smoke test on PATH.
set -euo pipefail

command -v expect >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/prompt.sh" <<'EOF'
#!/usr/bin/env sh
printf 'Name: '
read -r name
printf 'Hello %s\n' "$name"
EOF
chmod 0755 "$tmp/prompt.sh"

cat >"$tmp/test.exp" <<'EOF'
set timeout 10
log_user 0
spawn -noecho [lindex $argv 0]
expect {
  "Name: " { send "world\r" }
  timeout { puts stderr "Timed out waiting for prompt"; exit 1 }
  eof { puts stderr "Unexpected EOF before prompt"; exit 1 }
}
expect {
  "Hello world" { }
  timeout { puts stderr "Timed out waiting for greeting"; exit 1 }
  eof { puts stderr "Expected greeting not observed"; exit 1 }
}
expect eof
EOF

expect -f "$tmp/test.exp" -- "$tmp/prompt.sh"
