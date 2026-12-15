#!/usr/bin/env bash
# Install prebuilt micromamba binary from a standalone file or extracted directory into PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_path=$1
prefix=$2

if [ -f "$source_path" ]; then
  binary=$source_path
elif [ -f "$source_path/bin/micromamba" ]; then
  binary="$source_path/bin/micromamba"
elif [ -f "$source_path/micromamba" ]; then
  binary="$source_path/micromamba"
else
  echo "Prebuilt micromamba binary not found at $source_path" >&2
  exit 1
fi

if [ -n "${SHA256:-}" ]; then
  expected=$(LC_ALL=C awk 'NF >= 1 { sub(/\r$/, ""); print tolower($1); exit }' <"$SHA256")
  if [ -z "$expected" ]; then
    echo "No SHA-256 digest found in $SHA256" >&2
    exit 1
  fi
  if command -v sha256sum >/dev/null 2>&1; then
    raw=$(sha256sum <"$binary")
    actual=$(printf '%s\n' "$raw" | LC_ALL=C awk '{ print tolower($1) }')
  elif command -v shasum >/dev/null 2>&1; then
    raw=$(shasum -a 256 <"$binary")
    actual=$(printf '%s\n' "$raw" | LC_ALL=C awk '{ print tolower($1) }')
  else
    echo "Neither sha256sum nor shasum found on PATH" >&2
    exit 1
  fi
  if [ "$actual" != "$expected" ]; then
    echo "SHA-256 mismatch for $binary: expected $expected, got $actual" >&2
    exit 1
  fi
fi

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$binary" "$prefix/bin/micromamba"
