#!/usr/bin/env bash
# Build and install FreeBayes and helper scripts via Meson and Ninja.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: $0 <source_dir> <prefix> [jobs]" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${3:-1}

parent_dir=$(dirname -- "$prefix")
prefix_base=$(basename -- "$prefix")
abs_parent=$(CDPATH='' cd -- "$parent_dir" && pwd)
abs_prefix="${abs_parent%/}/$prefix_base"

prefer_system_deps=${PREFER_SYSTEM_DEPS:-true}
static_build=${STATIC:-false}

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

meson_args=(
  setup
  "$build_dir"
  "$source_dir"
  "--prefix=$abs_prefix"
  --buildtype=release
  "-Dprefer_system_deps=$prefer_system_deps"
  "-Dstatic=$static_build"
)

if [ -n "${MESON_FLAGS:-}" ]; then
  extra_meson=()
  IFS=' ' read -r -a extra_meson <<<"$MESON_FLAGS"
  meson_args+=(${extra_meson[@]+"${extra_meson[@]}"})
fi

meson "${meson_args[@]}"
ninja -C "$build_dir" -j "$jobs"
ninja -C "$build_dir" install

if [ -d "$source_dir/scripts" ]; then
  mkdir -p -- "$abs_prefix/bin"
  for script in \
    freebayes-parallel \
    fasta_generate_regions.py \
    coverage_to_regions.py \
    split_ref_by_bai_datasize.py \
    vcffirstheader; do
    if [ -f "$source_dir/scripts/$script" ]; then
      install -m 0755 -- "$source_dir/scripts/$script" "$abs_prefix/bin/$script"
    fi
  done
fi
