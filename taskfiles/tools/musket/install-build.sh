#!/usr/bin/env bash
# Compile and install Musket from extracted SOURCE into new PREFIX with MACROS overrides.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
prefix_abs="$prefix_parent/$(basename -- "$2")"

jobs=${JOBS:-1}
max_seq_length=${MAX_SEQ_LENGTH:-1000}
max_kmer_size=${MAX_KMER_SIZE:-28}
macros="-DMAX_SEQ_LENGTH=${max_seq_length} -DMAX_KMER_SIZE=${max_kmer_size}"

make_args=(-C "$source_dir" -j "$jobs" "MACROS=$macros")

if [ -n "${CXX:-}" ]; then
  make_args+=("CXX=$CXX")
fi
if [ -n "${CXXFLAGS:-}" ]; then
  make_args+=("CXXFLAGS=${CXXFLAGS} ${macros}")
fi
if [ -n "${LDLIBS:-}" ]; then
  make_args+=("LDLIBS=$LDLIBS")
fi

extra_make=()
if [ -n "${MAKE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_make <<<"$MAKE_FLAGS"
fi

make "${make_args[@]}" "${extra_make[@]+"${extra_make[@]}"}" all

mkdir -p -- "$prefix_abs/bin" "$prefix_abs/share/musket"
install -m 0755 -- "$source_dir/musket" "$prefix_abs/bin/musket"

for doc in "$source_dir/LICENSE" "$source_dir/README"; do
  if [ -f "$doc" ]; then
    install -m 0644 -- "$doc" "$prefix_abs/share/musket/$(basename -- "$doc")"
  fi
done
