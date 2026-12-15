#!/usr/bin/env bash
# Compile and install voutcn/megahit from extracted source into a new PREFIX via CMake.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
build_type=${BUILD_TYPE:-Release}
jobs=${JOBS:-1}

abs_prefix="$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)/$(basename -- "$prefix")"

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

cmake_args=(
  -S "$source_dir"
  -B "$build_dir"
  "-DCMAKE_BUILD_TYPE=$build_type"
  "-DCMAKE_INSTALL_PREFIX=$abs_prefix"
)

# CMake 4.x dropped compatibility with cmake_minimum_required < 3.5 (MEGAHIT 1.2.9 uses 2.8).
cmake_major=$(cmake --version | awk 'NR==1 { split($3, v, "."); print v[1] }')
if [ -n "$cmake_major" ] && [ "$cmake_major" -ge 4 ] 2>/dev/null; then
  cmake_args+=("-DCMAKE_POLICY_VERSION_MINIMUM=3.5")
fi

if [ -n "${CC:-}" ]; then
  cmake_args+=("-DCMAKE_C_COMPILER=$CC")
fi
if [ -n "${CXX:-}" ]; then
  cmake_args+=("-DCMAKE_CXX_COMPILER=$CXX")
fi
if [ -n "${CFLAGS:-}" ]; then
  cmake_args+=("-DCMAKE_C_FLAGS=$CFLAGS")
fi
if [ -n "${CXXFLAGS:-}" ]; then
  cmake_args+=("-DCMAKE_CXX_FLAGS=$CXXFLAGS")
fi
if [ -n "${LDFLAGS:-}" ]; then
  cmake_args+=("-DCMAKE_EXE_LINKER_FLAGS=$LDFLAGS")
fi
if [ -n "${CMAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$CMAKE_FLAGS"
  cmake_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

cmake "${cmake_args[@]}"
cmake --build "$build_dir" --parallel "$jobs"
cmake --install "$build_dir" --prefix "$abs_prefix"

if [ ! -x "$abs_prefix/bin/megahit" ]; then
  echo "MEGAHIT install finished without producing $abs_prefix/bin/megahit" >&2
  exit 1
fi
