#!/usr/bin/env bash
# Verify optional SHA256SUMS and extract downloaded Firecrawl PDFium archive into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-pdfium.sh ARCHIVE PREFIX" >&2
  exit 2
fi

archive=$1
prefix=$2

if [ ! -f "$archive" ]; then
  echo "PDFium archive not found: $archive" >&2
  exit 1
fi

if [ -n "${SHA256SUMS:-}" ]; then
  if [ ! -f "$SHA256SUMS" ]; then
    echo "SHA256SUMS file not found: $SHA256SUMS" >&2
    exit 1
  fi

  archive_base=$(basename -- "$archive")
  expected=$(awk -v target="$archive_base" '$2 == target || $2 == "*" target { print $1; exit }' "$SHA256SUMS")
  if [ -z "$expected" ]; then
    echo "No SHA-256 entry for $archive_base in $SHA256SUMS" >&2
    exit 1
  fi

  if command -v sha256sum >/dev/null; then
    actual=$(sha256sum -- "$archive" | awk '{print $1}')
  elif command -v shasum >/dev/null; then
    actual=$(shasum -a 256 -- "$archive" | awk '{print $1}')
  else
    echo "Neither sha256sum nor shasum found to verify $archive" >&2
    exit 1
  fi

  if [ "$actual" != "$expected" ]; then
    echo "SHA-256 mismatch for $archive_base: expected $expected, got $actual" >&2
    exit 1
  fi
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

tar -xzf "$archive" -C "$tmp"

if [ ! -f "$tmp/lib/libpdfium.dylib" ] && [ ! -f "$tmp/lib/libpdfium.so" ] && [ ! -f "$tmp/bin/pdfium.dll" ]; then
  echo "Extracted archive does not contain an expected PDFium shared library" >&2
  exit 1
fi

mkdir -p -- "$prefix"
cp -RpP -- "$tmp"/. "$prefix"/
