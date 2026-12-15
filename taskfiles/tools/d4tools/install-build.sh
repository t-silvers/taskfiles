#!/usr/bin/env bash
# Build and install release d4tools (and optional d4binding C library) from an extracted 38/d4-format source tree.
set -euo pipefail

source_dir=$1
prefix=$2

cargo_flags=()
if [ -n "${CARGO_FLAGS:-}" ]; then
  read -r -a cargo_flags <<<"${CARGO_FLAGS}"
fi

if [ "${STATIC_RELOC:-}" = "1" ] || [ "${STATIC_RELOC:-}" = "true" ]; then
  (
    cd "$source_dir/d4tools"
    cargo rustc --release --bin d4tools "${cargo_flags[@]+"${cargo_flags[@]}"}" -- -C relocation-model=static
  )
else
  cargo build --manifest-path "$source_dir/Cargo.toml" --release --bin d4tools "${cargo_flags[@]+"${cargo_flags[@]}"}"
fi

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/target/release/d4tools" "$prefix/bin/d4tools"

if [ "${WITH_CBIND:-}" = "1" ] || [ "${WITH_CBIND:-}" = "true" ]; then
  cargo build --manifest-path "$source_dir/Cargo.toml" --release --package d4binding "${cargo_flags[@]+"${cargo_flags[@]}"}"
  mkdir -p -- "$prefix/lib" "$prefix/include"
  found_lib=0
  for lib in \
    "$source_dir/target/release/libd4binding.so" \
    "$source_dir/target/release/libd4binding.dylib"; do
    if [ -f "$lib" ]; then
      install -m 0755 -- "$lib" "$prefix/lib/$(basename "$lib")"
      found_lib=1
    fi
  done
  if [ -f "$source_dir/target/release/libd4binding.a" ]; then
    install -m 0644 -- "$source_dir/target/release/libd4binding.a" "$prefix/lib/libd4binding.a"
    found_lib=1
  fi
  if [ "$found_lib" -eq 0 ]; then
    echo "d4binding library artifact not found in $source_dir/target/release" >&2
    exit 1
  fi
  if [ -d "$source_dir/d4binding/include" ]; then
    for hdr in "$source_dir/d4binding/include"/*.h; do
      if [ -f "$hdr" ]; then
        install -m 0644 -- "$hdr" "$prefix/include/$(basename "$hdr")"
      fi
    done
  fi
fi
