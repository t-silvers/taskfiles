#!/usr/bin/env bash
# Run an isolated dotenvx get and run smoke test on PATH without touching keyrings.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf 'DOTENVX_SMOKE=ok\n' >"$tmp/.env"

got=$(dotenvx get DOTENVX_SMOKE -f "$tmp/.env")
test "$got" = "ok"

ran=$(dotenvx run -f "$tmp/.env" -- printenv DOTENVX_SMOKE)
test "$ran" = "ok"
