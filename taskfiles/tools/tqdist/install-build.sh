#!/usr/bin/env bash
# Configure, build, test, and install tqDist from an extracted source directory into a new prefix.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  printf 'usage: %s <source_dir> <prefix>\n' "$0" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_dir=$2
build_type=${BUILD_TYPE:-Release}
jobs=${JOBS:-1}

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

cmake_args=(
  -S "$source_dir"
  -B "$build_dir"
  -DCMAKE_BUILD_TYPE="$build_type"
  -DCMAKE_INSTALL_PREFIX="$prefix_dir"
)

# tqDist 1.0.2 declares cmake_minimum_required(VERSION 2.8); CMake 4+ requires policy floor >= 3.5.
cmake_major=$(cmake --version | awk 'NR==1 { split($3, v, "."); print v[1] }')
if [ -n "$cmake_major" ] && [ "$cmake_major" -ge 4 ] 2>/dev/null; then
  cmake_args+=(-DCMAKE_POLICY_VERSION_MINIMUM=3.5)
fi

if [ -n "${CC:-}" ]; then
  cmake_args+=(-DCMAKE_C_COMPILER="$CC")
fi
if [ -n "${CXX:-}" ]; then
  cmake_args+=(-DCMAKE_CXX_COMPILER="$CXX")
fi
if [ -n "${CMAKE_FLAGS:-}" ]; then
  extra_flags=()
  IFS=' ' read -r -a extra_flags <<<"$CMAKE_FLAGS"
  cmake_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

cmake "${cmake_args[@]}"
cmake --build "$build_dir" --parallel "$jobs"

if [ "${SKIP_TEST:-false}" != "true" ]; then
  ctest --test-dir "$build_dir" --output-on-failure
fi

cmake --install "$build_dir" --prefix "$prefix_dir"
