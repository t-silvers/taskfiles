#!/usr/bin/env bash
# Install extracted prebuilt Plass and PenguiN binaries and docs from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

for bin in plass penguin; do
  if [ ! -x "$source_dir/bin/$bin" ]; then
    echo "Prebuilt $bin binary not found at $source_dir/bin/$bin" >&2
    exit 1
  fi
done

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/bin/plass" "$prefix/bin/plass"
install -m 0755 -- "$source_dir/bin/penguin" "$prefix/bin/penguin"

for doc in README.md LICENCE.md LICENSE.md; do
  if [ -f "$source_dir/$doc" ]; then
    mkdir -p -- "$prefix/share/doc/plass"
    install -m 0644 -- "$source_dir/$doc" "$prefix/share/doc/plass/$doc"
  fi
done
