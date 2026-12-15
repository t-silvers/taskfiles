#!/usr/bin/env bash
# Install prebuilt Bowtie 2 executables from extracted SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

mkdir -p -- "$prefix/bin"
installed=0
for path in "$source_dir"/bowtie2*; do
  if [ -f "$path" ] && [ -x "$path" ]; then
    install -m 0755 -- "$path" "$prefix/bin/$(basename -- "$path")"
    installed=$((installed + 1))
  fi
done

if [ "$installed" -eq 0 ]; then
  echo "No executable bowtie2* binaries found in $source_dir" >&2
  exit 1
fi
