#!/usr/bin/env bash
# Compile and install brentp/mosdepth from extracted SOURCE into new PREFIX using Nim.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
prefix_abs="$prefix_parent/$(basename -- "$2")"

if [ ! -f "$source_dir/mosdepth.nim" ] || [ ! -f "$source_dir/mosdepth.nimble" ]; then
  echo "mosdepth source (mosdepth.nim and mosdepth.nimble) not found in $source_dir" >&2
  exit 1
fi

cd -- "$source_dir"

if [ "${SKIP_NIMBLE:-}" != "true" ]; then
  nimble install -y --depsOnly
fi

nim_args=(-d:release --mm:refc)

if [ "${USE_D4:-}" = "true" ]; then
  nim_args+=(-d:d4)
fi

if [ -n "${HTSLIB_LIB_DIR:-}" ]; then
  nim_args+=("--passL:-L${HTSLIB_LIB_DIR}" "--passL:-Wl,-rpath,${HTSLIB_LIB_DIR}")
fi

if [ -n "${HTSLIB_INCLUDE_DIR:-}" ]; then
  nim_args+=("--passC:-I${HTSLIB_INCLUDE_DIR}")
fi

if [ -n "${D4_LIB_DIR:-}" ]; then
  nim_args+=("--passL:-L${D4_LIB_DIR}")
fi

if [ -n "${D4_INCLUDE_DIR:-}" ]; then
  nim_args+=("--passC:-I${D4_INCLUDE_DIR}")
fi

extra_flags=()
if [ -n "${NIM_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$NIM_FLAGS"
fi

nim c "${nim_args[@]}" "${extra_flags[@]+"${extra_flags[@]}"}" -o:"$source_dir/mosdepth" "$source_dir/mosdepth.nim"

mkdir -p -- "$prefix_abs/bin"
install -m 0755 -- "$source_dir/mosdepth" "$prefix_abs/bin/mosdepth"
