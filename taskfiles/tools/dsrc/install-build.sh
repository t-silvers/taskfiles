#!/usr/bin/env bash
# Compile and install refresh-bio/DSRC from extracted source into a new prefix.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${JOBS:-1}

if [ -n "${MAKEFILE:-}" ]; then
  makefile=$MAKEFILE
elif [ "$(uname -s)" = "Darwin" ]; then
  makefile=Makefile.osx
else
  makefile=Makefile.c++11
fi

if [ ! -f "$source_dir/$makefile" ]; then
  echo "DSRC makefile not found: $source_dir/$makefile" >&2
  exit 1
fi

make_args=(-C "$source_dir" -f "$makefile" -j "$jobs")

if [ -n "${CXX:-}" ]; then
  make_args+=("CXX=$CXX")
fi

if [ -n "${CXXFLAGS:-}" ]; then
  make_args+=("CXXFLAGS=$CXXFLAGS")
else
  case "$(uname -m)" in
    arm64 | aarch64)
      # Upstream Makefiles hardcode -m64, which fails on ARM64 toolchains.
      make_args+=("CXXFLAGS=-O2 -DNDEBUG -D_FILE_OFFSET_BITS=64 -D_LARGEFILE64_SOURCE -Wall -std=c++11")
      ;;
  esac
fi

if [ -n "${LDFLAGS:-}" ]; then
  make_args+=("DEP_LIBS=$LDFLAGS -lpthread")
fi

if [ -n "${MAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$MAKE_FLAGS"
  make_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

make "${make_args[@]}" bin

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/bin/dsrc" "$prefix/bin/dsrc"
