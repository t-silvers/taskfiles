#!/usr/bin/env bash
# Verify label-studio version inside an isolated temp data directory so
# database initialization/migrations never touch the user's default data dir.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

out=$(LABEL_STUDIO_BASE_DATA_DIR="$tmp" label-studio version --data-dir "$tmp")
case "$out" in
  *"Label Studio version:"*) ;;
  *)
    printf 'unexpected label-studio version output:\n%s\n' "$out" >&2
    exit 1
    ;;
esac
