#!/usr/bin/env bash
# Configure, build, and install unprivileged Apptainer from extracted SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX [BUILDDIR]" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
prefix="$prefix_parent/$(basename -- "$2")"
if [ "$#" -eq 3 ] && [ -n "$3" ]; then
  build_parent=$(CDPATH='' cd -- "$(dirname -- "$3")" && pwd)
  build_dir="$build_parent/$(basename -- "$3")"
else
  build_dir="$source_dir/builddir"
fi

jobs=${JOBS:-1}

mconfig_flags=()
if [ -n "${MCONFIG_FLAGS:-}" ]; then
  read -r -a mconfig_flags <<<"$MCONFIG_FLAGS"
fi

make_flags=()
if [ -n "${MAKE_FLAGS:-}" ]; then
  read -r -a make_flags <<<"$MAKE_FLAGS"
fi

(
  cd -- "$source_dir"
  ./mconfig --without-suid --prefix="$prefix" -b "$build_dir" ${mconfig_flags[@]+"${mconfig_flags[@]}"}
)
make -C "$build_dir" -j "$jobs" ${make_flags[@]+"${make_flags[@]}"}
make -C "$build_dir" install
