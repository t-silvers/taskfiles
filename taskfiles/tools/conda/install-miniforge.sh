#!/usr/bin/env bash
# Verify optional SHA-256 checksum and run Miniforge3 installer in batch mode into PREFIX.
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: install-miniforge.sh INSTALLER PREFIX [FLAGS...]" >&2
  exit 2
fi

installer=$1
prefix=$2
shift 2

if [ -n "${SHA256:-}" ]; then
  expected=$(LC_ALL=C awk 'NF >= 1 { sub(/\r$/, ""); print tolower($1); exit }' <"$SHA256")
  if [ -z "$expected" ]; then
    echo "No SHA-256 digest found in $SHA256" >&2
    exit 1
  fi
  if command -v sha256sum >/dev/null 2>&1; then
    raw=$(sha256sum <"$installer")
    actual=$(printf '%s\n' "$raw" | LC_ALL=C awk '{ print tolower($1) }')
  elif command -v shasum >/dev/null 2>&1; then
    raw=$(shasum -a 256 <"$installer")
    actual=$(printf '%s\n' "$raw" | LC_ALL=C awk '{ print tolower($1) }')
  else
    echo "Neither sha256sum nor shasum found on PATH" >&2
    exit 1
  fi
  if [ "$actual" != "$expected" ]; then
    echo "SHA-256 mismatch for $installer: expected $expected, got $actual" >&2
    exit 1
  fi
fi

if [ "$#" -gt 0 ]; then
  exec bash "$installer" -b -p "$prefix" "$@"
else
  exec bash "$installer" -b -p "$prefix"
fi
