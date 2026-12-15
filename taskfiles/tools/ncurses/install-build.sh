#!/usr/bin/env bash
# Configure out-of-tree, compile, and install GNU ncurses from SOURCE into a new PREFIX.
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

abs_source=$(CDPATH='' cd -- "$source_dir" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="${prefix_parent%/}/$(basename -- "$prefix")"

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

configure_args=(
  "--prefix=$abs_prefix"
  --without-debug
  --without-ada
)

if [ "${SHARED:-true}" = "true" ]; then
  configure_args+=(--with-shared)
fi

if [ "${WIDEC:-true}" = "true" ]; then
  configure_args+=(--enable-widec)
fi

pc_files=${PC_FILES:-auto}
if [ "$pc_files" = "true" ] || { [ "$pc_files" = "auto" ] && command -v pkg-config >/dev/null 2>&1; }; then
  configure_args+=(
    --enable-pc-files
    "--with-pkg-config-libdir=$abs_prefix/lib/pkgconfig"
  )
fi

if [ -n "${CC:-}" ]; then
  configure_args+=("CC=$CC")
fi

if [ -n "${CXX:-}" ]; then
  configure_args+=("CXX=$CXX")
fi

if [ -n "${CFLAGS:-}" ]; then
  configure_args+=("CFLAGS=$CFLAGS")
fi

if [ -n "${CPPFLAGS:-}" ]; then
  configure_args+=("CPPFLAGS=$CPPFLAGS")
fi

if [ -n "${LDFLAGS:-}" ]; then
  configure_args+=("LDFLAGS=$LDFLAGS")
fi

if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$CONFIGURE_FLAGS"
  configure_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

(
  cd -- "$build_dir"
  "$abs_source/configure" "${configure_args[@]}"
  make -j "$jobs"
  make -j1 install
)
