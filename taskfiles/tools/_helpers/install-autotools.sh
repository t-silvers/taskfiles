#!/usr/bin/env bash
# Configure, compile, optionally check, and install an Autotools project from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-autotools.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_raw=${2%/}
if [ -z "$prefix_raw" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$prefix_raw")" && pwd)
abs_prefix="${prefix_parent%/}/$(basename -- "$prefix_raw")"
jobs=${JOBS:-1}

configure_args=("--prefix=$abs_prefix")
if [ -n "${CC:-}" ]; then
  configure_args+=("CC=$CC")
fi
if [ -n "${CXX:-}" ]; then
  configure_args+=("CXX=$CXX")
fi
if [ -n "${CFLAGS:-}" ]; then
  configure_args+=("CFLAGS=$CFLAGS")
fi
if [ -n "${CXXFLAGS:-}" ]; then
  configure_args+=("CXXFLAGS=$CXXFLAGS")
fi
if [ -n "${CPPFLAGS:-}" ]; then
  configure_args+=("CPPFLAGS=$CPPFLAGS")
fi
if [ -n "${LDFLAGS:-}" ]; then
  configure_args+=("LDFLAGS=$LDFLAGS")
fi
if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  extra_cfg=()
  IFS=' ' read -r -a extra_cfg <<<"$CONFIGURE_FLAGS"
  configure_args+=(${extra_cfg[@]+"${extra_cfg[@]}"})
fi

make_args=("-j" "$jobs")
extra_make=()
if [ -n "${MAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_make <<<"$MAKE_FLAGS"
  make_args+=(${extra_make[@]+"${extra_make[@]}"})
fi

(
  cd -- "$source_dir"
  case "${AUTORECONF:-}" in
    1 | true | TRUE | yes | YES)
      autoreconf -i -f
      ;;
    *)
      if [ ! -f ./configure ] && [ -f ./autogen.sh ]; then
        ./autogen.sh
      elif [ ! -f ./configure ]; then
        autoreconf -i -f
      fi
      ;;
  esac
  ./configure "${configure_args[@]}"
  make "${make_args[@]}"
  case "${RUN_CHECK:-}" in
    1 | true | TRUE | yes | YES)
      make ${extra_make[@]+"${extra_make[@]}"} check
      ;;
  esac
  make ${extra_make[@]+"${extra_make[@]}"} install
)
