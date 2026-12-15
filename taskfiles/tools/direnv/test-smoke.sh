#!/usr/bin/env bash
# Run an isolated direnv allow, exec, and deny smoke test in a temporary directory.
set -euo pipefail

# Resolve symlinks (e.g. macOS /var -> /private/var) so direnv allow/exec hash identical paths.
tmpdir=$(CDPATH='' cd -- "$(mktemp -d)" && pwd -P)
trap 'rm -rf -- "$tmpdir"' EXIT

export HOME="$tmpdir/home"
export XDG_DATA_HOME="$tmpdir/data"
export XDG_CONFIG_HOME="$tmpdir/config"
export DIRENV_CONFIG="$tmpdir/config/direnv"
export DIRENV_LOG_FORMAT=""
unset DIRENV_DISABLE DIRENV_DIR DIRENV_FILE DIRENV_WATCHES DIRENV_DIFF

mkdir -p -- "$HOME" "$XDG_DATA_HOME" "$DIRENV_CONFIG" "$tmpdir/project"
printf 'export DIRENV_SMOKE_TOKEN=ok\n' >"$tmpdir/project/.envrc"

direnv allow "$tmpdir/project"
got=$(direnv exec "$tmpdir/project" printenv DIRENV_SMOKE_TOKEN)
if [ "$got" != ok ]; then
  echo "Expected DIRENV_SMOKE_TOKEN=ok from direnv exec, got: $got" >&2
  exit 1
fi

direnv deny "$tmpdir/project"
