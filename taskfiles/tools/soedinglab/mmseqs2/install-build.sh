#!/usr/bin/env bash
# Build and install MMseqs2 from extracted SOURCE into new PREFIX via out-of-source CMake.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
abs_prefix="$prefix_parent/$(basename -- "$2")"
jobs=${JOBS:-1}

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

cmake_args=(-S "$source_dir" -B "$build_dir" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$abs_prefix")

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

case "${SIMD:-}" in
  '' | native) ;;
  avx512) cmake_args+=(-DHAVE_AVX512=1) ;;
  avx2) cmake_args+=(-DHAVE_AVX2=1) ;;
  sse41) cmake_args+=(-DHAVE_SSE4_1=1) ;;
  sse2) cmake_args+=(-DHAVE_SSE2=1) ;;
  arm8) cmake_args+=(-DHAVE_ARM8=1) ;;
  power9) cmake_args+=(-DHAVE_POWER9=1) ;;
  power8) cmake_args+=(-DHAVE_POWER8=1) ;;
  s390x) cmake_args+=(-DHAVE_S390X=1) ;;
  *)
    echo "Unsupported SIMD target: $SIMD (expected native, avx512, avx2, sse41, sse2, arm8, power9, power8, or s390x)" >&2
    exit 2
    ;;
esac

case "${MPI:-}" in
  1 | true | yes) cmake_args+=(-DHAVE_MPI=1) ;;
  '' | 0 | false | no) ;;
  *)
    echo "Unsupported MPI value: $MPI (expected true or false)" >&2
    exit 2
    ;;
esac

case "${INT64_IDS:-}" in
  1 | true | yes) cmake_args+=(-DMMSEQS_INT64_IDS=1) ;;
  '' | 0 | false | no) ;;
  *)
    echo "Unsupported INT64_IDS value: $INT64_IDS (expected true or false)" >&2
    exit 2
    ;;
esac

case "${GPU:-}" in
  '' | off | none | false | 0) ;;
  cuda) cmake_args+=(-DENABLE_CUDA=1) ;;
  hip) cmake_args+=(-DENABLE_HIP=1) ;;
  metal) cmake_args+=(-DENABLE_METAL=1) ;;
  *)
    echo "Unsupported GPU value: $GPU (expected off, cuda, hip, or metal)" >&2
    exit 2
    ;;
esac

case "${REQUIRE_OPENMP:-}" in
  '' | 1 | true | yes) ;;
  0 | false | no) cmake_args+=(-DREQUIRE_OPENMP=0) ;;
  *)
    echo "Unsupported REQUIRE_OPENMP value: $REQUIRE_OPENMP (expected true or false)" >&2
    exit 2
    ;;
esac

if [ -n "${VERSION_OVERRIDE:-}" ]; then
  cmake_args+=(-DVERSION_OVERRIDE="$VERSION_OVERRIDE")
fi

if [ -n "${CMAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_cmake <<<"$CMAKE_FLAGS"
  cmake_args+=("${extra_cmake[@]+"${extra_cmake[@]}"}")
fi

cmake "${cmake_args[@]}"
cmake --build "$build_dir" --parallel "$jobs"
cmake --install "$build_dir"
