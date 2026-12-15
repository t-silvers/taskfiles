#!/usr/bin/env bash
# Build release vcf2parquet CLI from extracted Rust source and install into PREFIX/bin.
set -euo pipefail

source_dir=$1
prefix=$2

cargo_args=(build --manifest-path "$source_dir/Cargo.toml" --release)

# v0.4.x-v0.5.x workspace gates the CLI binary behind required-features = ["bin"];
# main/0.6.0+ builds src/bin/vcf2parquet.rs directly without a bin feature.
if grep -q 'required-features.*bin' "$source_dir/Cargo.toml"; then
  cargo_args+=(--features bin)
fi

if [ -n "${CARGO_FLAGS:-}" ]; then
  extra_flags=()
  IFS=' ' read -r -a extra_flags <<<"$CARGO_FLAGS"
  cargo_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

cargo "${cargo_args[@]}"

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$source_dir/target/release/vcf2parquet" "$prefix/bin/vcf2parquet"
