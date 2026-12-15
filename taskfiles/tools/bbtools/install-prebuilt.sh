#!/usr/bin/env bash
# Install extracted BBTools (bbmap/) tree into PREFIX/share/bbtools and symlink scripts into PREFIX/bin.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

mkdir -p -- "$prefix/bin" "$prefix/share/bbtools"
cp -R -- "$source_dir"/. "$prefix/share/bbtools/"

for script in "$prefix/share/bbtools"/*.sh; do
  [ -f "$script" ] || continue
  name=$(basename -- "$script")
  case "$name" in
    calcmem.sh) continue ;;
  esac
  chmod 0755 -- "$script"
  ln -s -- "../share/bbtools/$name" "$prefix/bin/$name"
done
