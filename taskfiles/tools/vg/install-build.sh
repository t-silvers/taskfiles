#!/usr/bin/env bash
# Compile vgteam/vg from an extracted release source tarball and install bin/vg into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
abs_prefix="$prefix_parent/$(basename -- "$2")"
jobs=${JOBS:-1}
static_build=${STATIC:-false}
enable_curl=${CURL:-false}

make_args=(-C "$source_dir" -j "$jobs")

if [ "$enable_curl" = "true" ]; then
  make_args+=(curl=on)
fi

if [ -n "${MAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_make <<<"$MAKE_FLAGS"
  make_args+=("${extra_make[@]+"${extra_make[@]}"}")
fi

if [ "$static_build" = "true" ]; then
  make "${make_args[@]}" static
else
  make "${make_args[@]}"
fi

if [ ! -x "$source_dir/bin/vg" ]; then
  echo "Expected compiled vg binary not found at $source_dir/bin/vg" >&2
  exit 1
fi

mkdir -p -- "$abs_prefix/bin"
install -m 0755 -- "$source_dir/bin/vg" "$abs_prefix/bin/vg"
