#!/usr/bin/env bash
# Install extracted prebuilt MEGAHIT executables into a new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ -f "$source_dir/bin/megahit" ]; then
  bin_dir="$source_dir/bin"
elif [ -f "$source_dir/megahit" ]; then
  bin_dir="$source_dir"
else
  echo "Prebuilt megahit executable not found in $source_dir/bin or $source_dir" >&2
  exit 1
fi

for req in megahit megahit_core megahit_toolkit; do
  if [ ! -f "$bin_dir/$req" ]; then
    echo "Required MEGAHIT executable missing: $bin_dir/$req" >&2
    exit 1
  fi
done

mkdir -p -- "$prefix/bin"
for bin in megahit megahit_core megahit_core_no_hw_accel megahit_core_popcnt megahit_toolkit; do
  if [ -f "$bin_dir/$bin" ]; then
    install -m 0755 -- "$bin_dir/$bin" "$prefix/bin/$bin"
  fi
done
