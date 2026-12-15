#!/usr/bin/env bash
# Install extracted prebuilt ablab/spades tree from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ ! -x "$source_dir/bin/spades.py" ] || [ ! -x "$source_dir/bin/spades-core" ] || [ ! -f "$source_dir/share/spades/VERSION" ]; then
  echo "Prebuilt SPAdes layout (bin/spades.py, bin/spades-core, share/spades/VERSION) not found in $source_dir" >&2
  exit 1
fi

mkdir -p -- "$prefix"

for subdir in bin share include lib; do
  if [ -d "$source_dir/$subdir" ]; then
    cp -RpP -- "$source_dir/$subdir" "$prefix/$subdir"
  fi
done
