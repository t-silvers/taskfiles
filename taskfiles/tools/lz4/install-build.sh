#!/usr/bin/env bash
# Build and install lz4/lz4 CLI, libraries, headers, and man pages into a new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=${2%/}
jobs=${JOBS:-1}

if [ -z "$prefix" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi

prefix_parent=$(cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="${prefix_parent%/}/$(basename -- "$prefix")"

make_args=("PREFIX=$abs_prefix")

if [ -n "${BUILD_STATIC:-}" ]; then
  make_args+=("BUILD_STATIC=$BUILD_STATIC")
fi

if [ -n "${CC:-}" ]; then
  make_args+=("CC=$CC")
fi

if [ -n "${CFLAGS:-}" ]; then
  make_args+=("CFLAGS=$CFLAGS")
fi

if [ -n "${CPPFLAGS:-}" ]; then
  make_args+=("CPPFLAGS=$CPPFLAGS")
fi

if [ -n "${LDFLAGS:-}" ]; then
  make_args+=("LDFLAGS=$LDFLAGS")
fi

if [ -n "${MAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$MAKE_FLAGS"
  make_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

make -C "$source_dir" -j "$jobs" "${make_args[@]}"
make -C "$source_dir" -j1 "${make_args[@]}" install
