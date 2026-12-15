#!/usr/bin/env bash
# Install extracted prebuilt Falco binaries and share data from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ ! -x "$source_dir/bin/falco" ]; then
  echo "Prebuilt falco binary not found at $source_dir/bin/falco" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/bin/falco" "$prefix/bin/falco"

if [ -d "$source_dir/share/falco" ]; then
  mkdir -p -- "$prefix/share/falco"
  for file in "$source_dir/share/falco"/*; do
    if [ -f "$file" ]; then
      install -m 0644 -- "$file" "$prefix/share/falco/$(basename -- "$file")"
    fi
  done
fi
