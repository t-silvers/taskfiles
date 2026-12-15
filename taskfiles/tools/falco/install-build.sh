#!/usr/bin/env bash
# Build and install Falco (v2 CMake or v1 Autotools) from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${JOBS:-1}

parent_dir=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="$parent_dir/$(basename -- "$prefix")"

if [ -f "$source_dir/CMakeLists.txt" ]; then
  if ! command -v cmake >/dev/null; then
    echo "cmake not found (required for Falco v2.0+)" >&2
    exit 1
  fi

  build_dir=$(mktemp -d)
  trap 'rm -rf -- "$build_dir"' EXIT

  cmake_args=(-S "$source_dir" -B "$build_dir" -DCMAKE_BUILD_TYPE=Release)
  if [ -n "${CXX:-}" ]; then
    cmake_args+=(-DCMAKE_CXX_COMPILER="$CXX")
  fi
  if [ "${USE_ISAL:-}" = "true" ]; then
    cmake_args+=(-DUSE_ISAL=on)
  fi
  if [ "${USE_MMAP:-}" = "true" ]; then
    cmake_args+=(-DUSE_MMAP_FOR_PLAIN_FASTQ=on)
  fi
  if [ -n "${CMAKE_FLAGS:-}" ]; then
    IFS=' ' read -r -a extra_cmake <<<"$CMAKE_FLAGS"
    cmake_args+=("${extra_cmake[@]+"${extra_cmake[@]}"}")
  fi

  cmake "${cmake_args[@]}"
  cmake --build "$build_dir" -j "$jobs"
  cmake --install "$build_dir" --prefix "$abs_prefix"
elif [ -f "$source_dir/configure" ]; then
  if ! command -v make >/dev/null; then
    echo "make not found (required for Falco v1.x Autotools build)" >&2
    exit 1
  fi

  configure_args=(--prefix="$abs_prefix" "CXXFLAGS=${CXXFLAGS:--O3 -Wall}")
  if [ -n "${CXX:-}" ]; then
    configure_args+=("CXX=$CXX")
  fi
  if [ "${ENABLE_HTS:-}" = "true" ]; then
    configure_args+=(--enable-hts)
  fi
  if [ -n "${CONFIGURE_FLAGS:-}" ]; then
    IFS=' ' read -r -a extra_conf <<<"$CONFIGURE_FLAGS"
    configure_args+=("${extra_conf[@]+"${extra_conf[@]}"}")
  fi

  (
    cd -- "$source_dir"
    ./configure "${configure_args[@]}"
    make -j "$jobs" all
    make install
  )
else
  echo "Neither CMakeLists.txt nor configure found in $source_dir" >&2
  exit 1
fi
