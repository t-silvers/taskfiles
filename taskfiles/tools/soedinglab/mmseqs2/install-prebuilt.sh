#!/usr/bin/env bash
# Install extracted prebuilt MMseqs2 binary, completion helper, matrices, and docs into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ ! -x "$source_dir/bin/mmseqs" ]; then
  echo "Prebuilt mmseqs binary not found at $source_dir/bin/mmseqs" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/bin/mmseqs" "$prefix/bin/mmseqs"

if [ -f "$source_dir/util/bash-completion.sh" ]; then
  mkdir -p -- "$prefix/util"
  install -m 0644 -- "$source_dir/util/bash-completion.sh" "$prefix/util/bash-completion.sh"
fi

if [ -d "$source_dir/matrices" ]; then
  mkdir -p -- "$prefix/share/mmseqs/matrices"
  for file in "$source_dir/matrices"/*; do
    if [ -f "$file" ]; then
      install -m 0644 -- "$file" "$prefix/share/mmseqs/matrices/$(basename -- "$file")"
    fi
  done
fi

for doc in userguide.pdf README.md LICENSE.md; do
  if [ -f "$source_dir/$doc" ]; then
    mkdir -p -- "$prefix/share/doc/mmseqs"
    install -m 0644 -- "$source_dir/$doc" "$prefix/share/doc/mmseqs/$doc"
  fi
done
