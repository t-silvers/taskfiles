#!/usr/bin/env bash
# Verify a file against an expected SHA-256 hex digest (macOS + Linux portable).
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: sha256-verify.sh FILE EXPECTED_SHA256" >&2
  exit 2
fi

file=$1
raw_expected=$2

if [[ "$raw_expected" == *$'\n'* ]] || ! LC_ALL=C test -n "$raw_expected" || ! (
  LC_ALL=C
  [[ "$raw_expected" =~ ^[0-9A-Fa-f]{64}$ ]]
); then
  echo "Invalid SHA-256 digest (expected 64 hex characters): $raw_expected" >&2
  exit 2
fi
expected=$(printf '%s' "$raw_expected" | LC_ALL=C tr '[:upper:]' '[:lower:]')

if [ ! -f "$file" ]; then
  echo "File not found: $file" >&2
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum <"$file" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  actual=$(shasum -a 256 <"$file" | awk '{print $1}')
else
  echo "Neither sha256sum nor shasum is installed" >&2
  exit 127
fi

if [ "$actual" != "$expected" ]; then
  printf 'SHA-256 mismatch for %s\n  expected: %s\n  actual:   %s\n' "$file" "$expected" "$actual" >&2
  exit 1
fi

printf 'SHA-256 ok: %s\n' "$file"
