#!/usr/bin/env bash
# Configure, compile, and install an NCBI C++ Toolkit release (BLAST+, Magic-BLAST) from SOURCE/c++ into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-cxx-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=${2%/}
if [ -z "$prefix" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi

jobs=${JOBS:-1}
build_root=${BUILD_ROOT:-ReleaseMT}

configure_flags=()
if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a configure_flags <<<"$CONFIGURE_FLAGS"
fi

abs_source=$(CDPATH='' cd -- "$source_dir" && pwd)
abs_prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="${abs_prefix_parent%/}/$(basename -- "$prefix")"

case "$build_root" in
  /*) abs_build_root=$build_root ;;
  *) abs_build_root="$abs_source/c++/$build_root" ;;
esac

(
  cd -- "$abs_source/c++"
  ./configure \
    --with-build-root="$abs_build_root" \
    --prefix="$abs_prefix" \
    --without-debug \
    --with-mt \
    ${configure_flags[@]+"${configure_flags[@]}"}
)

make -C "$abs_build_root/build" -j "$jobs" all_r
make -C "$abs_build_root/build" install
