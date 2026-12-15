#!/usr/bin/env bash
# Configure, build, optionally check, and install R from an extracted CRAN source tree into a new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=${2%/}
jobs=${JOBS:-1}
enable_shlib=${ENABLE_SHLIB:-true}
memory_profiling=${MEMORY_PROFILING:-true}
with_lapack=${WITH_LAPACK:-false}
run_tests=${RUN_TESTS:-false}

if [ -z "$prefix" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi

prefix_parent=$(cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="${prefix_parent%/}/$(basename -- "$prefix")"

configure_args=("--prefix=$abs_prefix")

if [ "$enable_shlib" = "true" ]; then
  configure_args+=(--enable-R-shlib)
fi

if [ "$memory_profiling" = "true" ]; then
  configure_args+=(--enable-memory-profiling)
fi

if [ -n "${WITH_BLAS:-}" ]; then
  case "$WITH_BLAS" in
    true) configure_args+=(--with-blas) ;;
    false) configure_args+=(--without-blas) ;;
    *) configure_args+=("--with-blas=$WITH_BLAS") ;;
  esac
fi

if [ "$with_lapack" = "true" ]; then
  configure_args+=(--with-lapack)
fi

if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$CONFIGURE_FLAGS"
  configure_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

if [ -n "${CC:-}" ]; then
  export CC
fi
if [ -n "${CXX:-}" ]; then
  export CXX
fi
if [ -n "${FC:-}" ]; then
  export FC
fi
if [ -n "${CFLAGS:-}" ]; then
  export CFLAGS
fi
if [ -n "${LDFLAGS:-}" ]; then
  export LDFLAGS
fi

cd -- "$source_dir"
./configure "${configure_args[@]}"
make -j "$jobs"

if [ "$run_tests" = "true" ]; then
  make check
fi

make install
