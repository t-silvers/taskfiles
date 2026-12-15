#!/usr/bin/env bash
# Install prebuilt r-lib/rig binary (and bundled completions if present) from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_path=$1
prefix=${2%/}

if [ -z "$prefix" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi

if [ -f "$source_path" ]; then
  binary=$source_path
elif [ -f "$source_path/bin/rig" ]; then
  binary="$source_path/bin/rig"
elif [ -f "$source_path/rig" ]; then
  binary="$source_path/rig"
else
  echo "Prebuilt rig binary not found at $source_path" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$binary" "$prefix/bin/rig"

if [ -d "$source_path/share" ]; then
  cp -Rp -- "$source_path/share" "$prefix/share"
fi
