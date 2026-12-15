#!/usr/bin/env bash
# Build and install librsvg (including rsvg-convert) via Meson and Ninja.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: $0 <source_dir> <prefix> [jobs]" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${3:-1}
tests=${TESTS:-false}

parent_dir=$(dirname -- "$prefix")
prefix_base=$(basename -- "$prefix")
abs_parent=$(CDPATH='' cd -- "$parent_dir" && pwd)
abs_prefix="${abs_parent%/}/$prefix_base"

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT

meson_args=(
  setup
  "$build_dir"
  "$source_dir"
  "--prefix=$abs_prefix"
  --buildtype=release
  "-Dtests=$tests"
)

if [ -n "${MESON_FLAGS:-}" ]; then
  extra_meson=()
  IFS=' ' read -r -a extra_meson <<<"$MESON_FLAGS"
  meson_args+=(${extra_meson[@]+"${extra_meson[@]}"})
fi

meson "${meson_args[@]}"
ninja -C "$build_dir" -j "$jobs"
ninja -C "$build_dir" install
