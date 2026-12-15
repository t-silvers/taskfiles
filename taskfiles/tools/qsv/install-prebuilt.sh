#!/usr/bin/env bash
# Install prebuilt dathere/qsv binary (and any bundled sibling variants) into PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/qsv" "$prefix/bin/qsv"

for bin in qsvlite qsvdp qsvmcp; do
  if [ -f "$source_dir/$bin" ]; then
    install -m 0755 -- "$source_dir/$bin" "$prefix/bin/$bin"
  fi
done
