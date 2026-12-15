#!/usr/bin/env bash
# Extract downloaded ONNX Runtime archive into new PREFIX (normalizing top-level directory).
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-onnxruntime.sh ARCHIVE PREFIX" >&2
  exit 2
fi

archive=$1
prefix=$2

if [ ! -f "$archive" ]; then
  echo "ONNX Runtime archive not found: $archive" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

tar -xzf "$archive" -C "$tmp"

entries=()
for entry in "$tmp"/*; do
  if [ -e "$entry" ]; then
    entries+=("$entry")
  fi
done

if [ "${#entries[@]}" -eq 1 ] && [ -d "${entries[0]}" ]; then
  src_root=${entries[0]}
else
  src_root=$tmp
fi

if [ ! -d "$src_root/lib" ]; then
  echo "Extracted ONNX Runtime archive missing lib/ directory" >&2
  exit 1
fi

mkdir -p -- "$prefix"
cp -RpP -- "$src_root"/. "$prefix"/
