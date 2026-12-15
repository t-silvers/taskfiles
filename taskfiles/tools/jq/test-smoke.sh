#!/usr/bin/env bash
# Run offline jq filtering, key sorting, compacting, construction, literal-key, and exit-status smoke tests.
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)

name=$(printf '{"b":1,"a":{"name":"jq"}}\n' | jq -r -- '.a.name')
test "$name" = "jq"

sorted=$(printf '{"b":1,"a":2}\n' | jq -cS -- '.')
test "$sorted" = '{"a":2,"b":1}'

built=$(jq -cn --arg first "alpha" --arg second "beta" '{field1: $first, field2: $second}')
test "$built" = '{"field1":"alpha","field2":"beta"}'

printf '{"status":"ok"}\n' | jq -e --arg want "ok" 'select(.status == $want)' >/dev/null

if printf '{"status":"ok"}\n' | jq -e --arg want "fail" 'select(.status == $want)' >/dev/null; then
  printf 'expected jq -e to fail on non-matching select\n' >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cfg="$tmp/config.json"
printf '{"existing":"ok"}\n' >"$cfg"
"$script_dir/set-key.sh" "$cfg" "a.b" "literal value"
got=$(jq -r --arg key "a.b" '.[$key]' -- "$cfg")
test "$got" = "literal value"

ln -s "$cfg" "$tmp/link.json"
if "$script_dir/set-key.sh" "$tmp/link.json" "k" "v" 2>/dev/null; then
  printf 'expected set-key.sh to reject symlink target\n' >&2
  exit 1
fi
