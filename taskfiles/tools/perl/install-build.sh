#!/usr/bin/env bash
# Configure, build, optionally test, and install Perl from an extracted source tree into a new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=${2%/}
jobs=${JOBS:-1}
threads=${THREADS:-true}
shared_lib=${SHARED_LIB:-true}
run_tests=${RUN_TESTS:-false}

if [ -z "$prefix" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi

prefix_parent=$(cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="${prefix_parent%/}/$(basename -- "$prefix")"

configure_args=(-des "-Dprefix=$abs_prefix")

if [ "$threads" = "true" ]; then
  configure_args+=(-Dusethreads)
fi

if [ "$shared_lib" = "true" ]; then
  configure_args+=(-Duseshrplib)
fi

if [ -n "${CC:-}" ]; then
  configure_args+=("-Dcc=$CC")
fi

if [ -n "${CFLAGS:-}" ]; then
  configure_args+=("-Accflags=$CFLAGS")
fi

if [ -n "${LDFLAGS:-}" ]; then
  configure_args+=("-Aldflags=$LDFLAGS")
fi

if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$CONFIGURE_FLAGS"
  configure_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

cd -- "$source_dir"
./Configure "${configure_args[@]}"
make -j "$jobs"

if [ "$run_tests" = "true" ]; then
  TEST_JOBS="$jobs" make test_harness
fi

make install
