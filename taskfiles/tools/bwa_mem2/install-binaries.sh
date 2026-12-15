#!/usr/bin/env bash
# Install BWA-MEM2 dispatcher and sibling SIMD executables from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-binaries.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ ! -f "$source_dir/bwa-mem2" ] || [ ! -x "$source_dir/bwa-mem2" ]; then
  echo "Executable bwa-mem2 binary not found in $source_dir" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin"
installed=0
for path in "$source_dir"/bwa-mem2 "$source_dir"/bwa-mem2.*; do
  if [ -f "$path" ] && [ -x "$path" ]; then
    base=$(basename -- "$path")
    case "$base" in
      *.tar.* | *.bz2 | *.gz | *.zip | *.md | *.txt | *.1) continue ;;
    esac
    install -m 0755 -- "$path" "$prefix/bin/$base"
    installed=$((installed + 1))
  fi
done

if [ "$installed" -eq 0 ]; then
  echo "No executable bwa-mem2 binaries found in $source_dir" >&2
  exit 1
fi
