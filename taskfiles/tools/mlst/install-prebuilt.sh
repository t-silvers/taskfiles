#!/usr/bin/env bash
# Install extracted tseemann/mlst release tree (bin, scripts, perl5, db) into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ ! -f "$source_dir/bin/mlst" ] || [ ! -d "$source_dir/db" ] || [ ! -d "$source_dir/perl5" ]; then
  echo "mlst release layout (bin/mlst, db/, perl5/) not found in $source_dir" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin"

for script in "$source_dir/bin"/*; do
  if [ -f "$script" ]; then
    install -m 0755 -- "$script" "$prefix/bin/$(basename -- "$script")"
  fi
done

if [ -d "$source_dir/scripts" ]; then
  for helper in "$source_dir/scripts"/*; do
    if [ -f "$helper" ]; then
      install -m 0755 -- "$helper" "$prefix/bin/$(basename -- "$helper")"
    fi
  done
fi

cp -R -- "$source_dir/db" "$prefix/db"
cp -R -- "$source_dir/perl5" "$prefix/perl5"

for doc in "$source_dir/LICENSE" "$source_dir/README.md"; do
  if [ -f "$doc" ]; then
    mkdir -p -- "$prefix/share/mlst"
    install -m 0644 -- "$doc" "$prefix/share/mlst/$(basename -- "$doc")"
  fi
done
