#!/usr/bin/env bash
# Compile and install CD-HIT binaries, Perl scripts, and optional auxtools into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
prefix="$prefix_parent/$(basename -- "$2")"
bin_dir="$prefix/bin"
jobs=${JOBS:-1}

make_args=()
if [ -n "${CC:-}" ]; then
  make_args+=("CC=$CC")
fi

case "${OPENMP:-}" in
  no | 0 | false)
    make_args+=("openmp=no")
    ;;
  yes | 1 | true)
    make_args+=("openmp=yes")
    ;;
esac

case "${ZLIB:-}" in
  no | 0 | false)
    make_args+=("zlib=no")
    ;;
  yes | 1 | true)
    make_args+=("zlib=yes")
    ;;
esac

if [ -n "${MAX_SEQ:-}" ]; then
  make_args+=("MAX_SEQ=$MAX_SEQ")
fi

if [ -n "${MAKE_FLAGS:-}" ]; then
  read -r -a extra_flags <<<"$MAKE_FLAGS"
  make_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

make -C "$source_dir" -j "$jobs" ${make_args[@]+"${make_args[@]}"} all
mkdir -p -- "$bin_dir"
# CD-HIT's Makefile expects PREFIX to be the target bin/ directory itself.
make -C "$source_dir" PREFIX="$bin_dir" install

case "${AUXTOOLS:-}" in
  1 | true | yes)
    aux_args=()
    if [ -n "${CC:-}" ]; then
      aux_args+=("CC=$CC")
    fi
    make -C "$source_dir/cd-hit-auxtools" -j "$jobs" ${aux_args[@]+"${aux_args[@]}"} all
    for prog in cd-hit-dup cd-hit-lap read-linker; do
      install -m 0755 -- "$source_dir/cd-hit-auxtools/$prog" "$bin_dir/$prog"
    done
    ;;
esac
