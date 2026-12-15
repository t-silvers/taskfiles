#!/usr/bin/env bash
# Compile and install najoshi/sickle from an extracted source directory into a new prefix.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: $0 <source_dir> <prefix> [jobs]" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${3:-1}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cp -R -- "$source_dir/." "$tmp/"

version=$(sed -n 's/^VERSION[[:space:]]*=[[:space:]]*//p' "$tmp/Makefile" | head -n 1)
version=${version:-1.33}
cflags="-Wall -pedantic -DVERSION=${version} -fcommon${CFLAGS:+ ${CFLAGS}}"

make_args=("-C" "$tmp" "-j" "$jobs" "CFLAGS=${cflags}")
if [ -n "${CC:-}" ]; then
  make_args+=("CC=${CC}")
fi
if [ -n "${LDFLAGS:-}" ]; then
  make_args+=("LDFLAGS=${LDFLAGS}")
fi
if [ -n "${OPT:-}" ]; then
  make_args+=("OPT=${OPT}")
fi
if [ -n "${MAKE_FLAGS:-}" ]; then
  extra_make=()
  IFS=' ' read -r -a extra_make <<<"$MAKE_FLAGS"
  make_args+=(${extra_make[@]+"${extra_make[@]}"})
fi

make "${make_args[@]}" build

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$tmp/sickle" "$prefix/bin/sickle"
