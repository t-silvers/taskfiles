#!/usr/bin/env bash
# Compile and install bcgsc/ntCard (ntcard and nthll) from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${JOBS:-1}
user_cxxflags=${CXXFLAGS:--g -O3}
user_am_cxxflags=${AM_CXXFLAGS:--Wall -Wextra}

parent_dir=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="$parent_dir/$(basename -- "$prefix")"

configure_args=(--prefix="$abs_prefix")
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
  IFS=' ' read -r -a extra_conf <<<"$CONFIGURE_FLAGS"
  configure_args+=("${extra_conf[@]+"${extra_conf[@]}"}")
fi

extra_make=()
if [ -n "${MAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_make <<<"$MAKE_FLAGS"
fi

(
  cd -- "$source_dir"
  if [ ! -f configure ]; then
    if ! command -v autoreconf >/dev/null; then
      echo "autoreconf not found (required when building ntCard without a pre-generated configure script)" >&2
      exit 1
    fi
    ./autogen.sh
  fi

  # Upstream configure.ac leaves $CXXFLAGS and $CCFLAGS unquoted in `test -z`;
  # pass a single-word CXXFLAGS to configure and apply full CXXFLAGS +
  # warning-safe AM_CXXFLAGS (dropping upstream -Werror) during make.
  unset CCFLAGS
  CXXFLAGS=-O3 ./configure "${configure_args[@]}"
  make -j "$jobs" "AM_CXXFLAGS=$user_am_cxxflags" "CXXFLAGS=$user_cxxflags" "${extra_make[@]+"${extra_make[@]}"}"
  make install
)
