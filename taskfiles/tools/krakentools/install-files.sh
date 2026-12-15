#!/usr/bin/env bash
# Install KrakenTools Python scripts from SOURCE into new PREFIX/bin.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-files.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

mkdir -p -- "$prefix/bin"

installed=0
for script in "$source_dir"/*.py; do
  if [ -f "$script" ]; then
    base=$(basename -- "$script")
    install -m 0755 -- "$script" "$prefix/bin/$base"
    installed=$((installed + 1))
  fi
done

if [ -d "$source_dir/DiversityTools" ]; then
  for script in "$source_dir/DiversityTools"/*.py; do
    if [ -f "$script" ]; then
      base=$(basename -- "$script")
      install -m 0755 -- "$script" "$prefix/bin/$base"
      installed=$((installed + 1))
    fi
  done
fi

if [ "$installed" -eq 0 ]; then
  echo "No KrakenTools .py scripts found in $source_dir" >&2
  exit 1
fi
