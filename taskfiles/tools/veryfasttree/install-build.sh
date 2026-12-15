#!/usr/bin/env bash
# Build and install citiususc/veryfasttree from extracted SOURCE into new PREFIX via out-of-source CMake.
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
use_shared=${USE_SHARED:-false}
use_native=${USE_NATIVE:-true}
simd=${SIMD:-AUTO}
use_cuda=${USE_CUDA:-false}

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

cmake_args=(
  -S "$source_dir"
  -B "$build_dir"
  -DCMAKE_BUILD_TYPE="$build_type"
  -DCMAKE_INSTALL_PREFIX="$abs_prefix"
)

if [ "$use_shared" = "true" ]; then
  cmake_args+=(-DUSE_SHARED=ON)
else
  cmake_args+=(-DUSE_SHARED=OFF)
fi

if [ "$use_native" = "true" ]; then
  cmake_args+=(-DUSE_NATIVE=ON)
else
  cmake_args+=(-DUSE_NATIVE=OFF)
fi

# Note: upstream CMakeLists.txt spells SSE2/SSE4 options as USE_SEE2/USE_SEE4.
case "$simd" in
  AUTO) ;;
  SSE2) cmake_args+=(-DUSE_SEE2=ON) ;;
  SSE4) cmake_args+=(-DUSE_SEE4=ON) ;;
  AVX) cmake_args+=(-DUSE_AVX=ON) ;;
  AVX2) cmake_args+=(-DUSE_AVX2=ON) ;;
  AVX512) cmake_args+=(-DUSE_AVX512=ON) ;;
  *)
    echo "Unsupported SIMD value: $simd" >&2
    exit 2
    ;;
esac

if [ "$use_cuda" = "true" ]; then
  cmake_args+=(-DUSE_CUDA=ON)
  if [ -n "${CUDA_ARCH:-}" ]; then
    cmake_args+=(-DCUDA_ARCH="$CUDA_ARCH")
  fi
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

if [ -f "$source_dir/man/VeryFastTree.1" ]; then
  mkdir -p -- "$abs_prefix/share/man/man1"
  install -m 0644 -- "$source_dir/man/VeryFastTree.1" "$abs_prefix/share/man/man1/VeryFastTree.1"
fi
