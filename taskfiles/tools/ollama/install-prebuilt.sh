#!/usr/bin/env bash
# Install prebuilt ollama binary and bundled runtime libraries from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

mkdir -p -- "$prefix/bin"

if [ -f "$source_dir/bin/ollama" ]; then
  install -m 0755 -- "$source_dir/bin/ollama" "$prefix/bin/ollama"
  if [ -d "$source_dir/lib/ollama" ]; then
    mkdir -p -- "$prefix/lib"
    cp -RPp -- "$source_dir/lib/ollama" "$prefix/lib/ollama"
  fi
elif [ -f "$source_dir/ollama" ]; then
  install -m 0755 -- "$source_dir/ollama" "$prefix/bin/ollama"
  shopt -s nullglob
  companions=()
  for entry in "$source_dir"/*; do
    base=$(basename -- "$entry")
    if [ "$base" = "ollama" ]; then
      continue
    fi
    companions+=("$entry")
  done
  if [ "${#companions[@]}" -gt 0 ]; then
    mkdir -p -- "$prefix/lib/ollama"
    cp -RPp -- "${companions[@]}" "$prefix/lib/ollama/"
  fi
else
  echo "ollama binary not found in $source_dir" >&2
  exit 1
fi
