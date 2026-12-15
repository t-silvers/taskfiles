#!/usr/bin/env bash
# Copy extracted CmdStan SOURCE to new PREFIX and build stanc, stansummary, and diagnose.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
prefix="$prefix_parent/$(basename -- "$2")"

case "$prefix" in
  *[[:space:]]*)
    echo "CmdStan PREFIX must not contain whitespace (GNU Make limitation): $prefix" >&2
    exit 2
    ;;
esac

jobs=${JOBS:-1}

make_flags=()
if [ -n "${MAKE_FLAGS:-}" ]; then
  read -r -a make_flags <<<"$MAKE_FLAGS"
fi

cp -a -- "$source_dir" "$prefix"
make -C "$prefix" -j "$jobs" ${make_flags[@]+"${make_flags[@]}"} build
