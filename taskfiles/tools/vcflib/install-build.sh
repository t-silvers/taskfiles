#!/usr/bin/env bash
# Build and install vcflib/vcflib from extracted SOURCE into new PREFIX via out-of-source CMake.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
abs_prefix="$prefix_parent/$(basename -- "$2")"
jobs=${JOBS:-1}
build_type=${BUILD_TYPE:-Release}
zig_opt=${ZIG:-false}
wfa_gitmodule=${WFA_GITMODULE:-false}

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

cmake_args=(
  -S "$source_dir"
  -B "$build_dir"
  -DCMAKE_BUILD_TYPE="$build_type"
  -DCMAKE_INSTALL_PREFIX="$abs_prefix"
)

if [ "$zig_opt" = "true" ]; then
  cmake_args+=(-DZIG=ON)
else
  cmake_args+=(-DZIG=OFF)
fi

if [ "$wfa_gitmodule" = "true" ]; then
  cmake_args+=(-DWFA_GITMODULE=ON)
else
  cmake_args+=(-DWFA_GITMODULE=OFF)
fi

if [ "$(uname -s)" = "Darwin" ]; then
  cmake_args+=(-DCMAKE_INSTALL_RPATH="$abs_prefix/lib")
fi

if [ -n "${CC:-}" ]; then
  cmake_args+=(-DCMAKE_C_COMPILER="$CC")
fi
if [ -n "${CXX:-}" ]; then
  cmake_args+=(-DCMAKE_CXX_COMPILER="$CXX")
fi
if [ -n "${CFLAGS:-}" ]; then
  cmake_args+=(-DCMAKE_C_FLAGS="$CFLAGS")
fi
if [ -n "${CXXFLAGS:-}" ]; then
  cmake_args+=(-DCMAKE_CXX_FLAGS="$CXXFLAGS")
fi
if [ -n "${LDFLAGS:-}" ]; then
  cmake_args+=(-DCMAKE_EXE_LINKER_FLAGS="$LDFLAGS")
fi
if [ -n "${CMAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_cmake <<<"$CMAKE_FLAGS"
  cmake_args+=("${extra_cmake[@]+"${extra_cmake[@]}"}")
fi

cmake "${cmake_args[@]}"
cmake --build "$build_dir" --parallel "$jobs"
cmake --install "$build_dir"
